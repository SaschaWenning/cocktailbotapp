import io
import unittest
from unittest.mock import patch
from PIL import Image
import cocktailbot_server as server
import test_hardware


class PreviewImageTests(unittest.TestCase):
    def setUp(self):
        test_hardware.HardwareTests.setUp(self)
        buffer = io.BytesIO()
        Image.new('RGB', (2000, 1400), 'red').save(buffer, 'PNG')
        self.raw = buffer.getvalue()

    def tearDown(self):
        test_hardware.HardwareTests.tearDown(self)

    def test_preview_has_real_small_dimensions_and_full_image_keeps_its_size(self):
        small = self.app.post('/api/images/optimize?preview=1', data=self.raw)
        full = self.app.post('/api/images/optimize', data=self.raw)
        self.assertEqual(small.status_code, 200)
        self.assertEqual(full.status_code, 200)
        with Image.open(io.BytesIO(small.data)) as image:
            self.assertEqual(image.size, (320, 224))
        with Image.open(io.BytesIO(full.data)) as image:
            self.assertEqual(image.size, (1200, 840))
        small.close()
        full.close()

    def test_repeated_preview_does_not_decode_the_original_again(self):
        first = self.app.post('/api/images/optimize?preview=1', data=self.raw)
        with patch.object(server.Image, 'open', side_effect=AssertionError('unnecessary decode')):
            cached = self.app.post('/api/images/optimize?preview=1', data=self.raw)
        self.assertEqual(cached.status_code, 200)
        self.assertEqual(cached.data, first.data)
        first.close()
        cached.close()


if __name__ == '__main__':
    unittest.main()
