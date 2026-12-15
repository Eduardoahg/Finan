/// A row as text without its edit time and settings id: a restore re-stamps
/// rows and keeps the local settings id (sync).
String backupRow(Object r) => r
    .toString()
    .replaceAll(RegExp(r'updatedAt: \d+'), 'updatedAt: _')
    .replaceAll(RegExp(r'UserSettingsRow\(id: [^,]+'), 'UserSettingsRow(id: _');
