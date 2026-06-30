import 'dart:typed_data';
import 'package:usb_serial/usb_serial.dart';

class RfiStormService {
  UsbPort? _port;
  String _serialBuffer = "";
  String? _currentEpc;
  String? _currentRssi;

  Future<bool> connectToDevice() async {
    List<UsbDevice> devices = await UsbSerial.listDevices();   
    UsbDevice? tslDevice;
    
    for (var device in devices) {
      if (device.vid == 0x2D05) { 
        tslDevice = device;
        break;
      }
    }

    if (tslDevice == null) {
      print("Módulo RFID não encontrado.");
      return false;
    }

    _port = await tslDevice.create();
    bool openResult = await _port!.open();
    
    if (!openResult) {
      print("Falha ao abrir a porta USB.");
      return false;
    }
    await _port!.setDTR(true);
    await _port!.setRTS(true);
    await _port!.setPortParameters(
      921600, 
      UsbPort.DATABITS_8, 
      UsbPort.STOPBITS_1, 
      UsbPort.PARITY_NONE
    );

    _port!.inputStream!.listen((Uint8List data) {
      String responseStr = String.fromCharCodes(data);
      _handleIncomingData(responseStr);
    });

    return true;
  }

  Future<void> sendCommand(String command) async {
    if (_port == null) return;
    String formattedCommand = "$command\n"; // O protocolo exige o Line Feed
    await _port!.write(Uint8List.fromList(formattedCommand.codeUnits));
  }

  Future<void> startReading() async {
    await sendCommand('\$ba -go');
  }


  void _handleIncomingData(String dataChunk) {
    _serialBuffer += dataChunk;
    while (_serialBuffer.contains('\n')) {
      int lineEndIndex = _serialBuffer.indexOf('\n');
      String completeLine = _serialBuffer.substring(0, lineEndIndex).trim();
      _serialBuffer = _serialBuffer.substring(lineEndIndex + 1);
      
      _parseStormProtocol(completeLine);
    }
  }

  void _parseStormProtocol(String line) {
    if (line.isEmpty) return;
    if (line == 'TR:') {
      _currentEpc = null;
      _currentRssi = null;
      return;
    }

    if (line.startsWith('EP:')) {
      _currentEpc = line.substring(3).trim(); 
    } else if (line.startsWith('RI:')) {
      _currentRssi = line.substring(3).trim();
    }

    if (_currentEpc != null && _currentRssi != null) {
      print("🎯 Tag Lida! EPC: $_currentEpc | Sinal (RSSI): $_currentRssi");
      
      _currentEpc = null;
      _currentRssi = null;
    }

    if (line.startsWith('EC:')) {
      String status = line.substring(3).trim();
      if (status == '0') { 
        print("✅ Comando de leitura finalizado.");
      } else {
        print("❌ Erro no módulo. Código EC: $status");
      }
    }
  }

  void disconnect() {
    _port?.close();
    _port = null;
  }
}