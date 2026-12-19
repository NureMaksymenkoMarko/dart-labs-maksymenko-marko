import 'dart:io';

import 'package:lab4/lab4.dart';

Future<void> main(List<String> arguments) async {
  exitCode = await runCli(arguments, out: stdout.writeln, err: stderr.writeln);
}
