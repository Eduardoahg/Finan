import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'data/receipt_camera_channel.dart';
import 'domain/receipt_camera.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
ReceiptCamera receiptCamera(Ref ref) => MethodChannelReceiptCamera();
