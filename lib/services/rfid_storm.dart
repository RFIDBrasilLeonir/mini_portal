import 'dart:async';
import 'dart:typed_data';
import 'package:mini_portal_edge/config.dart';
import 'package:mini_portal_edge/main.dart';
import 'package:mini_portal_edge/model/antenna_model.dart';
import 'package:usb_serial/usb_serial.dart';

class ThingMagicRfidService {
  UsbPort? _port;
  final List<int> _rxBuffer = [];
 final Map<String,int> _filter = {};
  bool isConnect = false;
  Function(String hex)? callback;
  String lastEpc ="";


  bool _doFilter(String hex) {
    int now = DateTime.now().millisecondsSinceEpoch;
    if (_filter.containsKey(hex)) {
      if (now - _filter[hex]! > 10000) {
        _filter[hex] = now; 
        lastEpc = hex;
        return false;       
      } else {
        
        _filter[hex] = now; 
        return true;        
      }
    }
    lastEpc = hex;
    _filter[hex] = now;
    return false; 
  }


  Future<bool> connectToDevice({int baudRate = 115200}) async {
    List<UsbDevice> devices = await UsbSerial.listDevices();
    UsbDevice? tmDevice;

    for (var device in devices) {
      print(
        "Dispositivo: VID: ${device.vid} | PID: ${device.pid} | Produto: ${device.productName}",
      );
      if (device.vid == 8200) {
        tmDevice = device;
        break;
      }
    }

    if (tmDevice == null) {
   
      return false;
    }

    _port = await tmDevice.create();
    bool openResult = await _port!.open();

    if (!openResult) {
    
      return false;
    }

    await _port!.setDTR(true);
    await _port!.setRTS(true);

    await _port!.setPortParameters(
      baudRate,
      UsbPort.DATABITS_8,
      UsbPort.STOPBITS_1,
      UsbPort.PARITY_NONE,
    );

    _port!.inputStream!.listen((Uint8List data) {
      _handleIncomingBytes(data);
    });

    isConnect = true;

    Timer.periodic(Duration(seconds: 10), (e){
      print("alive");
      update.update();
    });
  

    Timer.periodic(Duration(minutes: 10), (e){
      
      _filter.removeWhere((s,i){
          int now = DateTime.now().millisecondsSinceEpoch;
          return  now - i > 10000;});
    
    });
 
    return true;
  }


 Future<void> startReadingSequence() async {
    print("Iniciando Leitor");
    
  
    await Future.delayed(const Duration(milliseconds: 500)); 


    List<List<int>> windowsSequence = [
      [0xFF, 0x03, 0x9A, 0x01, 0x0C, 0x00, 0xA3, 0x5D], 
      [0xFF, 0x03, 0x9B, 0x05, 0x02, 0x02, 0xDE, 0xEA], 
      [0xFF, 0x03, 0x9B, 0x05, 0x12, 0x00, 0xCE, 0xE8], 
      [0xFF, 0x03, 0x9B, 0x05, 0x16, 0x00, 0xCA, 0xE8], 
      [0xFF, 0x03, 0x9B, 0x05, 0x10, 0x00, 0xCC, 0xE8], 
      [0xFF, 0x03, 0x9B, 0x05, 0x11, 0x00, 0xCD, 0xE8], 
      [0xFF, 0x03, 0x9B, 0x05, 0x00, 0x00, 0xDC, 0xE8], 
      [0xFF, 0x04, 0x9B, 0x05, 0x01, 0x01, 0x00, 0xA2, 0xFD], 
      [0xFF, 0x15, 0x2F, 0x00, 0x00, 0x01, 0x22, 0x00, 0x00, 0x05, 0x0C, 0x22, 0x88, 0x10, 0x05, 0x1B, 0x03, 0xE8, 0x00, 0x00, 0x00, 0x57, 0x01, 0x00, 0x46, 0x8C] // Disparo de Leitura Contínua
    ];


    for (int i = 0; i < windowsSequence.length; i++) {
      print("Enviando pacote de configuração ${i + 1}...");
      
      List<int> rawFrame = windowsSequence[i];
      print("TX RAW (HEX): ${rawFrame.map((e) => e.toRadixString(16).padLeft(2, '0').toUpperCase()).join(' ')}");
      
      await _port!.write(Uint8List.fromList(rawFrame));
      await Future.delayed(const Duration(milliseconds: 150));
    }

    print("CONFIGURACAO OK");
  }


  List<int> _calculateCrc(List<int> data) {
    int crc = 0xFFFF;
    for (int b in data) {
      crc ^= (b << 8);
      for (int i = 0; i < 8; i++) {
        if ((crc & 0x8000) != 0) {
          crc = ((crc << 1) ^ 0x1021) & 0xFFFF;
        } else {
          crc = (crc << 1) & 0xFFFF;
        }
      }
    }
    return [crc >> 8, crc & 0xFF];
  }

  Future<void> _sendFrame(int opcode, List<int> payload) async {
    if (_port == null) return;

    int len = payload.length;


    List<int> dataForCrc = [len, opcode, ...payload];
    List<int> crc = _calculateCrc(dataForCrc);


    List<int> frame = [0xFF, ...dataForCrc, ...crc];

    print(
      "TX RAW (HEX): ${frame.map((e) => e.toRadixString(16).padLeft(2, '0').toUpperCase()).join(' ')}",
    );
    await _port!.write(Uint8List.fromList(frame));
  }

  Future<void> getVersion() async {
    print("Enviando comando: Get Version...");
    await _sendFrame(0x03, []); // Opcode 0x03
  }

  Future<void> setRegion() async {
    print("Enviando comando: Set Region (NA)...");
    await _sendFrame(0x29, [
      0x01,
    ]);
  }

  Future<void> setProtocol() async {
    print("Enviando comando: Set Protocol (GEN2)...");
    await _sendFrame(0x2B, [0x05]); 
  }

  Future<void> readTags() async {
    print("Enviando comando: Lendo Tags (Sync)...");
    await _sendFrame(0x22, [0x03, 0xE8]);
  }


  void _handleIncomingBytes(Uint8List dataChunk) {
    _rxBuffer.addAll(dataChunk);

    String hexOutput = dataChunk
        .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(' ');


    _parseMercuryProtocol();
  }

  void _parseMercuryProtocol() {
    while (_rxBuffer.isNotEmpty) {
      int startIndex = _rxBuffer.indexOf(0xFF); 

      if (startIndex == -1) {
        _rxBuffer.clear(); 
        return;
      }

      if (startIndex > 0) {
        _rxBuffer.removeRange(
          0,
          startIndex,
        ); 
      }

      if (_rxBuffer.length < 2)
        return;

      int payloadLength = _rxBuffer[1];

      int totalPacketSize = 7 + payloadLength;

      if (_rxBuffer.length >= totalPacketSize) {

        List<int> completePacket = _rxBuffer.sublist(0, totalPacketSize);
        _rxBuffer.removeRange(0, totalPacketSize);

        _processCompletePacket(completePacket);
      } else {

        break;
      }
    }
  }

  void _processCompletePacket(List<int> packet) {
    int length = packet[1];
    int opcode = packet[2];
    int statusHigh = packet[3];
    int statusLow = packet[4];
    int statusCode = (statusHigh << 8) | statusLow; 

    List<int> payload = packet.sublist(5, 5 + length);

    if (statusCode != 0) {
      return;
    }

    if (opcode == 0x22) {

      if (payload.length > 20) {

        int pcHigh = payload[17];

        int epcLengthInBytes = (pcHigh >> 3) * 2;

        int epcStartIndex = 19;

        if (epcStartIndex + epcLengthInBytes <= payload.length) {
          

          List<int> epcBytes = payload.sublist(epcStartIndex, epcStartIndex + epcLengthInBytes);
          String epcHex = epcBytes.map((e) => e.toRadixString(16).padLeft(2, '0').toUpperCase()).join('');
          
          
        if(!_doFilter(epcHex)){
          print("TAG  $epcHex");
          update.send.add(AntennaModel(epcHex));
          print(update.send.length);
        }
        
        }
      }
    }
  }

  Future<void> sendWindowsWakeUp() async {

    List<int> rawFrame = [0xFF, 0x03, 0x9A, 0x01, 0x0C, 0x00, 0xA3, 0x5D];
    await _port!.write(Uint8List.fromList(rawFrame));
  }

  void disconnect() {
    _port?.close();
    _port = null;
    isConnect = false;
  }



}
