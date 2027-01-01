import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/network/api_exception.dart';
import '../../tickets/domain/ticket_model.dart';
import '../data/organizer_check_in_repository.dart';

enum _GateStatus { success, paymentPending, error }

class _GateOverlayData {
  const _GateOverlayData({
    required this.status,
    required this.title,
    required this.subtitle,
    this.ticket,
    this.scannedQrToken,
    this.scannedTicketCode,
  });

  final _GateStatus status;
  final String title;
  final String subtitle;
  final TicketModel? ticket;
  final String? scannedQrToken;
  final String? scannedTicketCode;
}

class QrScannerScreen extends ConsumerStatefulWidget {
  const QrScannerScreen({
    required this.eventId,
    this.eventTitle,
    super.key,
  });

  final String eventId;
  final String? eventTitle;

  @override
  ConsumerState<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends ConsumerState<QrScannerScreen> {
  final MobileScannerController _scannerController = MobileScannerController();
  bool _isProcessing = false;
  bool _torchEnabled = false;
  _GateOverlayData? _overlay;

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing || _overlay != null) return;

    final rawValue = capture.barcodes
        .map((b) => b.rawValue?.trim())
        .firstWhere((v) => v != null && v.isNotEmpty, orElse: () => null);

    if (rawValue == null) return;
    await _submitCheckIn(qrToken: rawValue);
  }

  Future<void> _submitCheckIn({
    String? qrToken,
    String? ticketCode,
    bool confirmPayment = false,
  }) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      final result = await ref
          .read(organizerCheckInRepositoryProvider)
          .checkIn(
            eventId: widget.eventId,
            qrToken: qrToken,
            ticketCode: ticketCode,
            confirmPayment: confirmPayment,
          );

      if (!mounted) return;

      if (result.paymentPending) {
        await HapticFeedback.mediumImpact();
        setState(() {
          _isProcessing = false;
          _overlay = _GateOverlayData(
            status: _GateStatus.paymentPending,
            title: 'Pay at Venue Required',
            subtitle:
                'Collect ${result.ticket.paymentDisplayLabel} from ${result.ticket.attendeeName} (${result.ticket.ticketCode}).',
            ticket: result.ticket,
            scannedQrToken: qrToken,
            scannedTicketCode: ticketCode,
          );
        });
        return;
      }

      await HapticFeedback.heavyImpact();
      setState(() {
        _isProcessing = false;
        _overlay = _GateOverlayData(
          status: _GateStatus.success,
          title: 'Checked In!',
          subtitle:
              'Welcome, ${result.ticket.attendeeName} • ${result.ticket.ticketCode}',
          ticket: result.ticket,
        );
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      await HapticFeedback.vibrate();
      setState(() {
        _isProcessing = false;
        _overlay = _GateOverlayData(
          status: _GateStatus.error,
          title: e.statusCode == 409 ? 'Already Checked In' : 'Invalid Pass',
          subtitle: e.message,
        );
      });
    }
  }

  Future<void> _openManualCodeDialog() async {
    final controller = TextEditingController();
    final entered = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Manual Ticket Check-In'),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'Ticket Code',
            hintText: 'e.g. MEH-4F9A1C2E',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Verify'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (entered == null || entered.isEmpty || !mounted) return;
    setState(() => _overlay = null);
    await _submitCheckIn(ticketCode: entered.toUpperCase());
  }

  Future<void> _toggleTorch() async {
    await _scannerController.toggleTorch();
    if (!mounted) return;
    setState(() => _torchEnabled = !_torchEnabled);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.eventTitle ?? 'Gate QR Scanner'),
        actions: [
          IconButton(
            tooltip: 'Enter Ticket Code',
            onPressed: _isProcessing ? null : _openManualCodeDialog,
            icon: const Icon(Icons.keyboard_alt_outlined),
          ),
          IconButton(
            tooltip: 'Toggle Flash',
            onPressed: _toggleTorch,
            icon: Icon(
              _torchEnabled ? Icons.flash_on_rounded : Icons.flash_off_rounded,
            ),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _scannerController,
            onDetect: _onDetect,
          ),
          // Aiming reticle
          IgnorePointer(
            child: Center(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.85),
                    width: 3,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 28,
            child: _overlay != null
                ? _buildResultCard(theme, _overlay!)
                : Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          _isProcessing
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Icon(
                                  Icons.qr_code_scanner_rounded,
                                  color: theme.colorScheme.primary,
                                ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _isProcessing
                                  ? 'Verifying pass...'
                                  : 'Point camera at attendee QR pass',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          TextButton(
                            onPressed:
                                _isProcessing ? null : _openManualCodeDialog,
                            child: const Text('Type Code'),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard(ThemeData theme, _GateOverlayData data) {
    final (bgColor, fgColor, icon) = switch (data.status) {
      _GateStatus.success => (
        const Color(0xFF14532D),
        Colors.white,
        Icons.check_circle_rounded,
      ),
      _GateStatus.paymentPending => (
        const Color(0xFF78350F),
        Colors.white,
        Icons.payments_rounded,
      ),
      _GateStatus.error => (
        const Color(0xFF7F1D1D),
        Colors.white,
        Icons.cancel_rounded,
      ),
    };

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(18),
      elevation: 8,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: fgColor, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    data.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: fgColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              data.subtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: fgColor.withValues(alpha: 0.92),
              ),
            ),
            const SizedBox(height: 14),
            if (data.status == _GateStatus.paymentPending) ...[
              FilledButton(
                onPressed: _isProcessing
                    ? null
                    : () => _submitCheckIn(
                        qrToken: data.scannedQrToken,
                        ticketCode: data.scannedTicketCode,
                        confirmPayment: true,
                      ),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.amber.shade300,
                  foregroundColor: Colors.black,
                ),
                child: _isProcessing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Confirm Cash Collected & Check In'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => setState(() => _overlay = null),
                style: TextButton.styleFrom(foregroundColor: fgColor),
                child: const Text('Dismiss & Scan Next'),
              ),
            ] else
              FilledButton(
                onPressed: () => setState(() => _overlay = null),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: bgColor,
                ),
                child: const Text('Scan Next Pass'),
              ),
          ],
        ),
      ),
    );
  }
}
