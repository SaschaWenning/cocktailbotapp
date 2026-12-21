from pathlib import Path
from unittest.mock import patch
import unittest
from PIL import Image

import cocktailbot_server as server
import test_hardware


class LocalImageTests(unittest.TestCase):
    def setUp(self):
        test_hardware.HardwareTests.setUp(self)
        self.fake_home = Path(self.temp.name) / 'home'
        self.fake_home.mkdir()
        self.home_patch = patch.object(server.Path, 'home', return_value=self.fake_home)
        self.home_patch.start()
        self.usb = Path(self.temp.name) / 'usb'
        self.usb.mkdir()
        self.usb_patch = patch.dict(server.os.environ, {'COCKTAILBOT_USB_ROOTS': str(self.usb)})
        self.usb_patch.start()

    def tearDown(self):
        self.usb_patch.stop()
        self.home_patch.stop()
        test_hardware.HardwareTests.tearDown(self)

    def image(self, path):
        path.parent.mkdir(parents=True, exist_ok=True)
        Image.new('RGB', (40, 30), 'red').save(path)

    def test_local_picker_includes_only_approved_image_folders(self):
        self.image(self.fake_home/'Pictures/a.png')
        self.image(self.fake_home/'Downloads/b.jpg')
        self.image(self.usb/'c.webp')
        self.image(self.fake_home/'private/hidden.png')
        (self.fake_home/'Downloads/readme.txt').write_text('not an image')
        response = self.app.get('/api/images/local')
        self.assertEqual(response.status_code, 200)
        names = {row['name'] for row in response.json['images']}
        self.assertEqual(names, {'a.png', 'b.jpg', 'c.webp'})
        usb_names = {row['name'] for row in self.app.get('/api/images/usb').json['images']}
        self.assertEqual(usb_names, {'c.webp'})

    def test_selected_image_is_available_as_optimized_image_and_thumbnail(self):
        self.image(self.fake_home/'Pictures/a.png')
        token = self.app.get('/api/images/local').json['images'][0]['id']
        for suffix in ['', '&thumb=1']:
            response = self.app.get('/api/images/local/file?id='+token+suffix)
            self.assertEqual(response.status_code, 200)
            self.assertEqual(response.mimetype, 'image/jpeg')
            self.assertTrue(response.data.startswith(b'\xff\xd8'))
            response.close()

    def test_invalid_token_does_not_expose_a_file_path(self):
        response = self.app.get('/api/images/local/file?id=../../private/a.png')
        self.assertEqual(response.status_code, 404)

    def test_symlink_cannot_escape_an_allowed_folder(self):
        self.image(self.fake_home/'private/secret.png')
        (self.fake_home/'Pictures').mkdir()
        try:
            (self.fake_home/'Pictures/link.png').symlink_to(self.fake_home/'private/secret.png')
        except OSError:
            self.skipTest('Creating symlinks is not allowed on this test host')
        self.assertEqual(self.app.get('/api/images/local').json['images'], [])


if __name__ == '__main__':
    unittest.main()
