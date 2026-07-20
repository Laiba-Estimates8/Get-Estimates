class SelectedVerificationLicense {
  const SelectedVerificationLicense({
    required this.filePath,
    required this.fileName,
    required this.byteLength,
  });

  final String filePath;
  final String fileName;
  final int byteLength;

  String get extension {
    final normalized = fileName.trim();
    return normalized.contains('.')
        ? normalized.split('.').last.toLowerCase()
        : '';
  }

  String get contentType {
    return switch (extension) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      _ => 'application/octet-stream',
    };
  }

  String get sizeLabel {
    final sizeInMb = byteLength / (1024 * 1024);
    if (sizeInMb >= 1) {
      return '${sizeInMb.toStringAsFixed(sizeInMb >= 10 ? 0 : 1)} MB';
    }
    final sizeInKb = (byteLength / 1024).ceil();
    return '$sizeInKb KB';
  }
}
