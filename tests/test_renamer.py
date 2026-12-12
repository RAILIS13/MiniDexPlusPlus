import subprocess, pathlib, os, unittest
root=pathlib.Path(__file__).resolve().parents[1]
exe=pathlib.Path(os.getenv('MINIDEX_NATIVE',str(root/'build'/'minidex-native')))
def rename(src):
    return subprocess.run([str(exe)],input=src,text=True,capture_output=True,timeout=10)
class Tests(unittest.TestCase):
    def good(self,src):
        p=rename(src); self.assertEqual(p.returncode,0,p.stderr);self.assertIn('VALIDATED',p.stderr);return p.stdout
    def test_service(self):
        out=self.good('local v1 = game:GetService("TextService")\nreturn v1\n');self.assertIn('local TextService',out); self.assertNotIn('return v1',out)
    def test_shadow(self):
        out=self.good('local v1 = "hi"\ndo local v1 = {} print(v1) end\nreturn v1\n');self.assertIn('local text',out);self.assertIn('local items',out)
    def test_closure(self):
        out=self.good('local v1 = {}\nlocal function f() return v1 end\nreturn f\n');self.assertIn('return items',out)
    def test_strings_comments(self):
        out=self.good('local v1 = {} -- v1\nprint("v1",v1)\n'); self.assertIn('-- v1',out);self.assertIn('"v1",items',out)
    def test_collision(self):
        out=self.good('local items = 3\nlocal v1 = {}\nreturn items,v1\n');self.assertIn('items2',out)
    def test_unchanged(self):
        src='local meaningful = {}\nlocal v1 = 42\nreturn meaningful,v1\n';self.assertEqual(self.good(src),src)
    def test_typeof(self):
        out=self.good('local v1 = {}\nlocal x: typeof(v1) = {}\nreturn x,v1\n');self.assertIn('typeof(items)',out)
    def test_invalid(self): self.assertNotEqual(rename('local =').returncode,0)
    def test_parallel_locals(self):
        out=self.good('local v1,v2 = {}, "hello"\nreturn v1,v2\n');self.assertIn('items,text',out)
    def test_field_unchanged(self):
        out=self.good('local v1 = {}\nv1.v1 = 1\nreturn v1.v1\n');self.assertIn('items.v1',out)
if __name__=='__main__': unittest.main(verbosity=2)
