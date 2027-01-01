import unittest
from e11_mac_audit import efuse_check
from e11_lan_trial import select


class MacTest(unittest.TestCase):
    def test_policy(self):
        a, b, c, d = [bytes.fromhex(x+'0000000001') for x in ('02','04','08','0c')]
        refs = dict(zip(('ID3.first', 'ID3.second', 'ID2.wifi', 'ID4.bt'), (a,b,c,d)))
        self.assertEqual(select(refs, a, a, a, [a,c]), b)
        for bad in (None, b'', bytes(6), b'\xff'*6, a, c, d, b'\x01'+b[1:], b'\x06'+b[1:]):
            with self.subTest(bad=bad), self.assertRaises(ValueError):
                select({**refs, 'ID3.second': bad}, a, a, a, [])
        for params in [(b,a,a,[]), (a,b,a,[]), (a,a,b,[]), (a,a,a,[b])]:
            with self.assertRaises(ValueError):
                select(refs, *params)

    def test_map(self):
        x = bytes.fromhex('020000000001')
        row = '0x160\t'+'00 '*10+x.hex(' ')+'\n'
        text = 'Driver eFuse Map From HW\n'+row+'\nHW eFuse Map\n'+row
        self.assertEqual(efuse_check(text,x,x,None), dict(cache=True,current=True,permanent=True,ID2=None))
        for bad in (text+row, text.replace('From HW','From File'), text+'HW Autoload fail!!!', text[:-5], ''):
            with self.assertRaises(ValueError):
                efuse_check(bad,x,x,None)


if __name__ == '__main__':
    unittest.main()
