import 'package:flutter/material.dart';
import 'package:mini_portal_edge/main.dart';


class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SizedBox(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,

        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 600,
              height: 600,
              alignment: Alignment.center,
              child: !rfid.isConnect ?  ElevatedButton(

                onPressed: () async {
                  bool connected = await rfid.connectToDevice();
                  if (connected) {
                    await rfid.startReadingSequence();
                    setState(() {});
                  } else {

                  }
                },
                child: Padding(
                  padding: EdgeInsetsGeometry.all(25),
                  child: Text(
                    "Iniciar \nLeitura",
                    textAlign: TextAlign.center,
                    style: TextStyle(color:Color(0xff263163),  fontWeight: FontWeight.bold, fontSize: 30,),
                  ),
                ),
              ) : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Padding(
                    padding: EdgeInsetsGeometry.all(25),
                    child: Text("LEITOR CONECTADO", style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xff263163)),),
                  ),

                  ElevatedButton(

                onPressed: () async {
                
                    rfid.disconnect();
                    setState(() {});
                 
                },
                child: Padding(
                  padding: EdgeInsetsGeometry.all(15),
                  child: Text(
                    "Desconectar",
                    style: TextStyle(color: Colors.black),
                  ),
                ))
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
