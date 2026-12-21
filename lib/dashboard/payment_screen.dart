import 'package:flutter/material.dart';
import 'package:sd_school/api_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class PaymentWebView extends StatefulWidget {
  final String paymentUrl;
  final String successRedirectUrl;
  final String failureRedirectUrl;

  const PaymentWebView({
    super.key,
    required this.paymentUrl,
    required this.successRedirectUrl,
    required this.failureRedirectUrl,
  });

  @override
  State<PaymentWebView> createState() => _PaymentWebViewState();
}

class _PaymentWebViewState extends State<PaymentWebView> {
  late final WebViewController _controller;

  bool _isLoading = true;
  bool _resultHandled = false;

  bool _matchesUrl(String actual, String expected) {
    if (expected.trim().isEmpty) return false;

    final actualUri = Uri.tryParse(actual);
    final expectedUri = Uri.tryParse(expected);

    if (actualUri == null || expectedUri == null) return false;

    return actualUri.host.toLowerCase() == expectedUri.host.toLowerCase() &&
        actualUri.path.replaceAll(RegExp(r'/$'), '') ==
            expectedUri.path.replaceAll(RegExp(r'/$'), '');
  }

  void _finishPayment(String result) {
    if (_resultHandled || !mounted) return;

    _resultHandled = true;

  

    Navigator.pop(context, result);
  }

  @override
  void initState() {
    super.initState();

    debugPrint('PAYMENT URL: ${widget.paymentUrl}');
    debugPrint('SUCCESS URL: ${widget.successRedirectUrl}');
    debugPrint('FAILURE URL: ${widget.failureRedirectUrl}');

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            debugPrint('PAGE STARTED: $url');
          },
          onPageFinished: (url) {
            debugPrint('PAGE FINISHED: $url');

            if (mounted) {
              setState(() => _isLoading = false);
            }
          },
          onWebResourceError: (error) {
            debugPrint('WEBVIEW ERROR: ${error.description}');
          },
          onNavigationRequest: (request) async {
            final url = request.url;

            debugPrint('NAVIGATION URL: $url');

            // UPI app redirect
            if (url.startsWith('upi://') ||
                url.startsWith('phonepe://') ||
                url.startsWith('tez://') ||
                url.startsWith('paytmmp://') ||
                url.startsWith('intent://')) {
              final uri = Uri.tryParse(url);

              if (uri != null) {
                try {
                  final opened = await launchUrl(
                    uri,
                    mode: LaunchMode.externalApplication,
                  );

                  debugPrint('UPI APP OPENED: $opened');
                } catch (e) {
                  debugPrint('UPI OPEN ERROR: $e');
                }
              }

              return NavigationDecision.prevent;
            }

            // Confirmed success redirect
            if (_matchesUrl(url, widget.successRedirectUrl)) {
              debugPrint('SUCCESS REDIRECT MATCHED');
              _finishPayment('PAYMENT_COMPLETE');
              return NavigationDecision.prevent;
            }

            // Confirmed failure redirect only
            if (_matchesUrl(url, widget.failureRedirectUrl)) {
              debugPrint('FAILURE REDIRECT MATCHED');
              _finishPayment('PAYMENT_FAILED');
              return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.paymentUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete Payment'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
