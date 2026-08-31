


import 'package:mini_portal_edge/model/antenna_model.dart';

class Config {


  static String backend = "https://cbo.rfidfacil.com/api/v2/reader/read/4610304020331715";          ///"https://cbo.rfidfacil.com/api/v2/reader/read/4610304020331715"; #EDGE
  static String keepAlive = "https://a.services.rfidbrasil.com/api/v2/event/keepalive/4610304020331715";         ///"https://a.services.rfidbrasil.com/api/v2/event/keepalive/4610304020331715";  #EDGE
  static String username = "portal";
  static String pass = "RFIDBrasil";

  static final List<AntennaModel> send = [];


}