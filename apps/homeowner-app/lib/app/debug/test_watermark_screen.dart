import 'package:app/core/utils/app_debug_log.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class TestWatermarkScreen extends StatelessWidget {
  const TestWatermarkScreen({super.key});

  Future<void> _sendMonitoringVerification(BuildContext context) async {
    try {
      await ErrorMonitoringService().logEvent(
        'Homeowner monitoring verification event',
        data: const <String, dynamic>{
          'screen': 'diagnostics',
          'operation': 'monitoring_verification',
        },
      );

      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Monitoring verification event sent.')),
      );
    } catch (error, stackTrace) {
      appDebugLog('[MonitoringVerification] failed to send event: $error');
      appDebugStack(stackTrace: stackTrace);

      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to send monitoring verification event.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Watermark Asset Test')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // TEST 1: Image.asset alone
          const Text(
            'TEST 1: Image.asset() alone',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Container(
            width: 200,
            height: 150,
            decoration: BoxDecoration(color: Colors.blue[100]),
            child: Image.asset(
              'assets/images/home_owner_pdf_watermark.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stack) {
                appDebugLog('❌ TEST 1 ERROR: $error');
                return Container(
                  color: Colors.red,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error, color: Colors.white, size: 48),
                        const SizedBox(height: 8),
                        Text(
                          'ERROR:\n$error',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 32),

          // TEST 2: DecorationImage simple
          const Text(
            'TEST 2: DecorationImage (simple)',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Container(
            width: 200,
            height: 150,
            decoration: BoxDecoration(
              color: Colors.yellow[100],
              image: DecorationImage(
                image: AssetImage('assets/images/home_owner_pdf_watermark.png'),
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(height: 32),

          // TEST 3: DecorationImage + opacity high
          const Text(
            'TEST 3: DecorationImage + opacity 0.8',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Container(
            width: 200,
            height: 150,
            decoration: BoxDecoration(
              color: Colors.green[100],
              image: DecorationImage(
                image: AssetImage('assets/images/home_owner_pdf_watermark.png'),
                opacity: 0.8,
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(height: 32),

          // TEST 4: DecorationImage + SizedBox.expand
          const Text(
            'TEST 4: DecorationImage + SizedBox.expand',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Container(
            width: 200,
            height: 150,
            decoration: BoxDecoration(
              color: Colors.purple[100],
              image: DecorationImage(
                image: AssetImage('assets/images/home_owner_pdf_watermark.png'),
                opacity: 0.8,
                fit: BoxFit.contain,
              ),
            ),
            child: const SizedBox.expand(),
          ),
          const SizedBox(height: 32),

          // TEST 5: Just colored container (sanity check)
          const Text(
            'TEST 5: Colored container (should be visible)',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Container(width: 200, height: 150, color: Colors.red[300]),
          const SizedBox(height: 32),

          // TEST 6: Check console for asset errors
          ElevatedButton(
            onPressed: () {
              appDebugLog('═════════════════════════════════');
              appDebugLog('ASSET LOADING TEST');
              appDebugLog('═════════════════════════════════');

              try {
                final imageProvider = const AssetImage(
                  'assets/images/home_owner_pdf_watermark.png',
                );
                imageProvider
                    .resolve(ImageConfiguration.empty)
                    .addListener(
                      ImageStreamListener(
                        (image, synchronousCall) {
                          appDebugLog('✅ ASSET LOADED SUCCESSFULLY');
                          appDebugLog(
                            'Image size: ${image.image.width}x${image.image.height}',
                          );
                        },
                        onError: (error, stackTrace) {
                          appDebugLog('❌ ASSET FAILED TO LOAD');
                          appDebugLog('Error: $error');
                          appDebugStack(stackTrace: stackTrace);
                        },
                      ),
                    );
              } catch (e) {
                appDebugLog('❌ EXCEPTION: $e');
              }
            },
            child: const Text('Check Asset Loading (see console)'),
          ),
          if (kDebugMode) ...[
            const SizedBox(height: 32),
            const Text(
              'DEBUG: Monitoring verification',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () => _sendMonitoringVerification(context),
              child: const Text('Send Monitoring Verification Event'),
            ),
          ],
        ],
      ),
    );
  }
}
