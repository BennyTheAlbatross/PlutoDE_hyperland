#!/usr/bin/env python3
"""Read the desktop's synced Joplin profile without changing its database."""
import json
import sqlite3
from pathlib import Path

try:
    db = Path.home() / '.config/joplin-desktop/database.sqlite'
    with sqlite3.connect(db.as_uri() + '?mode=ro', uri=True, timeout=2) as connection:
        connection.row_factory = sqlite3.Row
        rows = connection.execute('''
            SELECT n.id, n.title, n.body, COALESCE(f.title, 'Unfiled') AS notebook,
                   n.parent_id AS notebookId, n.updated_time AS updatedTime
            FROM notes n LEFT JOIN folders f ON n.parent_id = f.id
            WHERE n.deleted_time = 0 AND n.encryption_applied = 0 AND n.is_conflict = 0
            ORDER BY n.updated_time DESC
        ''')
        notes = [dict(row) for row in rows]
        notebooks = [dict(row) for row in connection.execute("SELECT id, title FROM folders WHERE deleted_time = 0 AND encryption_applied = 0 ORDER BY title COLLATE NOCASE")]
        print(json.dumps({'notes': notes, 'notebooks': notebooks, 'error': ''}))
except (sqlite3.Error, OSError):
    print(json.dumps({'notes': [], 'error': 'Local Joplin profile unavailable. Open Joplin and sync first.'}))
