import 'dart:io';

import 'package:args/args.dart';
import 'package:lab4/lab4.dart';
import 'package:shelf/shelf_io.dart' as io;

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption('port', defaultsTo: '8080')
    ..addOption('data-dir', defaultsTo: 'data')
    ..addFlag('help', abbr: 'h', negatable: false);

  try {
    final options = parser.parse(arguments);

    if (options['help'] as bool) {
      stdout.writeln(parser.usage);
      return;
    }

    final port = int.tryParse(options['port'] as String);

    if (port == null || port < 1 || port > 65535) {
      throw const FormatException('Invalid port');
    }

    final repository = RecipeRepository(options['data-dir'] as String);

    final server = await io.serve(
      buildHandler(repository),
      InternetAddress.loopbackIPv4,
      port,
    );

    stdout.writeln('Server: http://127.0.0.1:${server.port}');
  } on FormatException catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  } on SocketException catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  }
}
