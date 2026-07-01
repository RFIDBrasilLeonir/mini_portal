




import 'package:dio/dio.dart';
import 'package:mini_portal_edge/config.dart';
import 'package:mini_portal_edge/model/antenna_model.dart';

class UpdateService {

  bool isOperating = false;
  String lastEpc = "";
  Dio dio = Dio();
  Map<String, String> headers = {
          "Authorization": "Basic cG9ydGFsOlJGSURCcmFzaWw=",
          "Content-Type": "application/json"
        };
  final List<AntennaModel> send = [];

  void keepAlive()async{
   
      Map<String, String> h = {
          "Authorization": "Basic cG9ydGFsOlJGSURCcmFzaWw=",
          "Content-Type": "application/json"
        };
    try{
       await dio.post(
        Config.keepAlive
        ,
        data: {
          "ip_address": "movel"
        },
        options: Options(headers: {
           "Authorization": "Basic cG9ydGFsOlJGSURCcmFzaWw=",
        },contentType: Headers.formUrlEncodedContentType,
        
        
        ), 
      );
    }on DioException catch (d, _){
      print(d.response?.data);
    }

  }
        

  void update() async {
    keepAlive();
  if (isOperating || send.isEmpty) {
    print("sem update");
    return;
  } else {
    isOperating = true;
    List<AntennaModel> list = List.from(send);
    send.clear();

    try {
      await dio.post(
        Config.backend,
        data: {
          "data": list.map((e) => e.toJson()).toList()
        },
        options: Options(headers: headers),
      );
      print("Update de ${list.length} itens realizado com sucesso.");
    } on DioException catch (d, _) {
      print("Erro: ${d.response?.statusCode}");

      send.addAll(list);
    }

    isOperating = false;
  }
}

  




}