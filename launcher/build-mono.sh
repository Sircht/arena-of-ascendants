#!/bin/bash
# Mono 6.12 com Facades, Roslyn e referências oficiais de .NET Framework 4.8.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p bin
: "${CSC:?caminho absoluto de tasks/net472/csc.exe}"
: "${NET48:?pasta de referências do .NET Framework 4.8}"
refs=(-noconfig -nostdlib+)
for dll in mscorlib System System.Core System.Xml System.Drawing System.Windows.Forms System.Runtime.Serialization System.IO.Compression System.IO.Compression.FileSystem; do
  refs+=("-r:$NET48/$dll.dll")
done
mono "$CSC" "${refs[@]}" @launcher.rsp
mono "$CSC" "${refs[@]}" @tests/tests.rsp
mono bin/Tests.exe
makensis -INPUTCHARSET UTF8 Setup.nsi
