// Real workspace presentation follows the same normalized position as the planets.
// No window geometry/layout changes; no hooks or patches to Hyprland functions.
#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/desktop/state/FocusState.hpp>
#include <hyprland/src/workspace/HLWorkspace.hpp>
#include <hyprland/src/state/workspace/State.hpp>
#include <hyprland/src/state/workspace/Resolver.hpp>
#include <hyprland/src/output/Monitor.hpp>
#include <hyprland/src/render/Renderer.hpp>
#include <hyprland/src/managers/SessionLockManager.hpp>
#include <hyprland/src/ipc/s2/S2.hpp>
extern "C" {
#include <lua.h>
#include <lauxlib.h>
}
#include <algorithm>
#include <chrono>
#include <cmath>
#include <stdexcept>
#include <vector>
#include "motion.hpp"

namespace {
using Clock = std::chrono::steady_clock;
struct Snapshot {
    PHLWORKSPACE workspace;
    Vector2D offset;
    float alpha;
    bool forced;
};
std::vector<Snapshot> snapshots;
PHLWORKSPACE origin, neighbor;
PHLMONITOR monitor;
CHyprSignalListener renderListener;
int originId = 0, neighborId = 0;
double position = 0, settleFrom = 0, settleTo = 0;
bool settling = false, committing = false;
Clock::time_point settleStart;

void emit(const char* phase, double amount = 0) {
    if (monitor)
        IPC::Socket2::sock()->postEvent({"custom", std::format("pluto-workspace,{},{},{},{}", phase, originId, monitor->m_name, amount)});
}
void remember(PHLWORKSPACE workspace) {
    if (!workspace || std::ranges::any_of(snapshots, [&](const auto& saved) { return saved.workspace == workspace; })) return;
    snapshots.push_back({workspace, workspace->m_renderOffset->goal(), workspace->m_alpha->goal(), workspace->m_forceRendering});
}
void restore() {
    for (const auto& saved : snapshots) {
        const bool active = saved.workspace->m_monitor && saved.workspace->m_monitor->m_activeWorkspace == saved.workspace;
        saved.workspace->m_renderOffset->setValueAndWarp(active ? Vector2D{} : saved.offset);
        saved.workspace->m_alpha->setValueAndWarp(active ? 1.F : saved.alpha);
        saved.workspace->m_forceRendering = saved.forced;
        saved.workspace->updateWindowDecos();
    }
    if (monitor && g_pHyprRenderer) g_pHyprRenderer->damageMonitor(monitor);
    snapshots.clear();
}
void reset() {
    restore();
    settling = false;
    origin.reset(); neighbor.reset(); monitor.reset();
    position = 0;
}
bool valid() {
    return origin && monitor && monitor->m_enabled && origin->m_monitor == monitor
        && monitor->m_activeWorkspace == origin && !g_pSessionLockManager->isSessionLocked();
}
void paint(double amount) {
    position = std::clamp(amount, -1.0, 1.0);
    // Neighbor is already captured during update; keep it through a return to zero.
    if (!origin || !monitor) return;
    const double width = monitor->m_size.x;
    origin->m_forceRendering = true;
    origin->m_renderOffset->setValueAndWarp(Vector2D{position * width, 0.0});
    origin->m_alpha->setValueAndWarp(1.F);
    if (neighbor) {
        neighbor->m_forceRendering = true;
        const double side = PlutoDrag::neighborSide(originId, neighborId);
        neighbor->m_renderOffset->setValueAndWarp(Vector2D{(position + side) * width, 0.0});
        neighbor->m_alpha->setValueAndWarp(1.F);
        neighbor->updateWindowDecos();
    }
    origin->updateWindowDecos();
    g_pHyprRenderer->damageMonitor(monitor);
}
int begin(lua_State* state) {
    reset();
    if (g_pSessionLockManager->isSessionLocked()) { lua_pushboolean(state, false); return 1; }
    monitor = Desktop::focusState()->monitor();
    if (!monitor || !monitor->m_activeWorkspace) { monitor.reset(); lua_pushboolean(state, false); return 1; }
    origin = monitor->m_activeWorkspace;
    originId = origin->numberedID().value_or(0);
    if (originId < 1 || originId > 10) { reset(); lua_pushboolean(state, false); return 1; }
    remember(origin);
    emit("start");
    lua_pushboolean(state, true);
    return 1;
}
int update(lua_State* state) {
    const double amount = luaL_checknumber(state, 1);
    if (!std::isfinite(amount) || !valid()) { emit("complete"); reset(); lua_pushboolean(state, false); return 1; }
    if (std::abs(amount) > 0.00001) {
        const int next = PlutoDrag::adjacent(originId, amount);
        if (next != neighborId || !neighbor) {
            // Restore a previously previewed neighbor on direction reversal.
            if (neighbor) {
                for (const auto& saved : snapshots) if (saved.workspace == neighbor) {
                    neighbor->m_renderOffset->setValueAndWarp(saved.offset);
                    neighbor->m_alpha->setValueAndWarp(saved.alpha);
                    neighbor->m_forceRendering = saved.forced;
                }
            }
            auto target = State::Workspace::resolver()->getWorkspaceTargetFromString(std::to_string(next), monitor);
            neighbor = State::Workspace::state()->find(target);
            if (!neighbor) {
                neighbor = State::Workspace::state()->create(target, monitor);
                if (neighbor) neighbor->ready();
            }
            // Never pull a workspace away from another display for a preview.
            if (!neighbor || neighbor->m_monitor != monitor) { emit("complete"); reset(); lua_pushboolean(state, false); return 1; }
            neighborId = next;
            remember(neighbor);
        }
    }
    paint(amount);
    emit("update", position);
    lua_pushboolean(state, true);
    return 1;
}
int finish(lua_State* state) {
    if (!valid()) { emit("complete"); reset(); return 0; }
    committing = lua_toboolean(state, 1) && neighbor;
    settling = true;
    settleFrom = position;
    settleTo = committing ? (position < 0 ? -1.0 : 1.0) : 0;
    settleStart = Clock::now();
    g_pHyprRenderer->damageMonitor(monitor);
    return 0;
}
void frame(PHLMONITOR output) {
    if (!settling || output != monitor) return;
    if (!valid()) { emit("complete"); reset(); return; }
    const double t = std::clamp(std::chrono::duration<double, std::milli>(Clock::now() - settleStart).count() / 180.0, 0.0, 1.0);
    paint(PlutoDrag::settle(settleFrom, settleTo, t * 180.0));
    emit("update", position);
    if (t < 1) return;
    settling = false;
    if (committing)
        HyprlandAPI::invokeHyprctlCommand("dispatch", std::format("hl.dsp.focus({{ workspace = {} }})", neighborId));
    // Finish atomically: cancel the compositor's redundant transition, then tell
    // the shell to expose the new stationary wallpaper in the same frame.
    restore();
    emit("complete");
    origin.reset(); neighbor.reset(); monitor.reset();
}
}

APICALL EXPORT std::string PLUGIN_API_VERSION() { return HYPRLAND_API_VERSION; }
APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    if (std::string(__hyprland_api_get_hash()) != __hyprland_api_get_client_hash())
        throw std::runtime_error("Pluto drag bridge must be rebuilt for this Hyprland version");
    if (!HyprlandAPI::addLuaFunction(handle, "pluto_drag", "begin", begin)
        || !HyprlandAPI::addLuaFunction(handle, "pluto_drag", "update", update)
        || !HyprlandAPI::addLuaFunction(handle, "pluto_drag", "finish", finish))
        throw std::runtime_error("Could not register Pluto drag callbacks");
    renderListener = Event::bus()->m_events.render.pre.listen(frame);
    return {"Pluto workspace drag", "Shared finger-controlled window and planet motion", "PlutoDE", "1.0"};
}
APICALL EXPORT void PLUGIN_EXIT() { emit("complete"); reset(); renderListener.reset(); }
