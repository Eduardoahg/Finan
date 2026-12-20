import 'package:finan_app/features/update/data/create_update_repository_io.dart';
import 'package:finan_app/features/update/data/io_update_repository.dart';
import 'package:finan_app/features/update/domain/release_version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('looks for new versions in the releases of the project', () {
    final repository = createUpdateRepository(ReleaseVersion.tryParse('0.0.6')!);
    expect(
      (repository as IoUpdateRepository).base.toString(),
      'https://github.com/Eduardoahg/Finan/releases',
    );
  });
}
