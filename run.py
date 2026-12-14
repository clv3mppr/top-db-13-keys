from pathlib import Path
import sqlite3,sys
ROOT=Path(__file__).resolve().parent
def execute(c,path):
    text=path.read_text(encoding='utf-8');buf='';error=False
    for line in text.splitlines():
        if line.strip()=='-- EXPECT_ERROR':error=True;continue
        buf+=line+'\n'
        if not sqlite3.complete_statement(buf):continue
        stmt=buf.strip();buf=''
        if not stmt:continue
        print('\nSQL:',stmt)
        try:
            cur=c.execute(stmt)
            if cur.description:
                print(' | '.join(x[0] for x in cur.description))
                for row in cur:print(' | '.join('NULL' if x is None else str(x) for x in row))
            elif cur.rowcount>=0:print('affected:',cur.rowcount)
            assert not error,'Expected error did not occur'
        except sqlite3.Error as e:
            if not error:raise
            print(type(e).__name__+': '+str(e))
        error=False
    if buf.strip() and not all(not line.strip() or line.lstrip().startswith('--') for line in buf.splitlines()):raise ValueError('incomplete SQL')
def build(c):
    for name in ['seed.sql', 'pr13.sql']:execute(c,ROOT/name)
if __name__=='__main__':
    # Исключительно отдельная учебная база в памяти, рабочие файлы пользователя не меняются.
    c=sqlite3.connect(':memory:',isolation_level=None)
    for passno in [1,2]:
        print('\n## Полная сборка',passno);build(c)
        assert c.execute('PRAGMA foreign_key_check').fetchall()==[]
        assert c.execute('SELECT COUNT(*) FROM orders_demo').fetchone()[0]==1 and c.execute('SELECT client_id FROM orders_null WHERE id=1').fetchone()[0] is None
    if 'pr19.sql' in ['seed.sql', 'pr13.sql']:
        import tempfile
        with tempfile.TemporaryDirectory() as tmp:
            path=Path(tmp)/'rental.db';disk=sqlite3.connect(path);c.backup(disk);disk.close()
            ro=sqlite3.connect(path.as_uri()+'?mode=ro',uri=True)
            print('READ ONLY SELECT:',ro.execute('SELECT COUNT(*) FROM clients').fetchone())
            try:ro.execute("INSERT INTO clients VALUES(99,'Читатель',NULL)")
            except sqlite3.OperationalError as e:print('READ ONLY INSERT:',str(e))
            else:raise AssertionError('read-only insert allowed')
            ro.close()
    print('PASS: две полные сборки, ограничения, контрольные числа и отсутствие разорванных ссылок.')
