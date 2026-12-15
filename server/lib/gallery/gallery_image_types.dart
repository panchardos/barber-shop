String? detectGalleryImageContentType(List<int> bytes) {
  if (_esJpeg(bytes)) return 'image/jpeg';
  if (_esPng(bytes)) return 'image/png';
  if (_esWebp(bytes)) return 'image/webp';
  return null;
}

bool _esJpeg(List<int> bytes) =>
    bytes.length >= 3 &&
    bytes[0] == 0xFF &&
    bytes[1] == 0xD8 &&
    bytes[2] == 0xFF;

bool _esPng(List<int> bytes) {
  const firma = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  if (bytes.length < firma.length) return false;
  for (var i = 0; i < firma.length; i++) {
    if (bytes[i] != firma[i]) return false;
  }
  return true;
}

bool _esWebp(List<int> bytes) =>
    bytes.length >= 12 &&
    bytes[0] == 0x52 &&
    bytes[1] == 0x49 &&
    bytes[2] == 0x46 &&
    bytes[3] == 0x46 &&
    bytes[8] == 0x57 &&
    bytes[9] == 0x45 &&
    bytes[10] == 0x42 &&
    bytes[11] == 0x50;
