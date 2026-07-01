


class AntennaModel {



  final int ant = 4;
  final String epc;
  late final int timestamp;
  bool isError = false;



  Map<String,dynamic> toJson() => {
    "epc":epc,
    "antenna":ant,
    "timestamp":timestamp
  };



AntennaModel(this.epc){
  timestamp = DateTime.now().millisecondsSinceEpoch;
}




}