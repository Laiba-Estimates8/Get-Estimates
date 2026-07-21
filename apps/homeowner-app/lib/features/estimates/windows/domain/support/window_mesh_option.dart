class WindowMeshOption {
  const WindowMeshOption._();

  static String? labelForType(String windowTypeId) {
    switch (windowTypeId.trim().toLowerCase()) {
      case 'sliding_window':
        return 'Mesh';
      case 'open_hinged_window':
        return 'Zigzag Fly Mesh';
      case 'fixed_window':
      default:
        return null;
    }
  }
}
