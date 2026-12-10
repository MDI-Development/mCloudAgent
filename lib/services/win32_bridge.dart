import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

// Predefined Windows registry root keys (sign-extended 64-bit handles per winreg.h)
const int _hkeyCurrentUser = -2147483647; // 0xFFFFFFFF80000001
const int _hkeyLocalMachine = -2147483646; // 0xFFFFFFFF80000002

const int _keyRead = 0x20019;
const int _keyWrite = 0x20006;
const int _keyAllAccess = 0xF003F;
const int _regSz = 1;
const int _regDword = 4;
const int _errorSuccess = 0;
const int _errorNoMoreItems = 259;

// SHChangeNotify constants
const int _shcneAssocChanged = 0x08000000;
const int _shcnfIdList = 0x0000;

// InternetGetCookieEx flag for HttpOnly cookies
const int _internetCookieHttponly = 0x2000;

const int _createNoWindow = 0x08000000;
const int _detachedProcess = 0x00000008;

final class _StartupInfoW extends Struct {
  @Uint32()
  external int cb;
  external Pointer<Utf16> lpReserved;
  external Pointer<Utf16> lpDesktop;
  external Pointer<Utf16> lpTitle;
  @Uint32()
  external int dwX;
  @Uint32()
  external int dwY;
  @Uint32()
  external int dwXSize;
  @Uint32()
  external int dwYSize;
  @Uint32()
  external int dwXCountChars;
  @Uint32()
  external int dwYCountChars;
  @Uint32()
  external int dwFillAttribute;
  @Uint32()
  external int dwFlags;
  @Uint16()
  external int wShowWindow;
  @Uint16()
  external int cbReserved2;
  external Pointer<Uint8> lpReserved2;
  @IntPtr()
  external int hStdInput;
  @IntPtr()
  external int hStdOutput;
  @IntPtr()
  external int hStdError;
}

final class _ProcessInformation extends Struct {
  @IntPtr()
  external int hProcess;
  @IntPtr()
  external int hThread;
  @Uint32()
  external int dwProcessId;
  @Uint32()
  external int dwThreadId;
}

typedef _CreateProcessWNative = Int32 Function(
  Pointer<Utf16> lpApplicationName,
  Pointer<Utf16> lpCommandLine,
  Pointer<Void> lpProcessAttributes,
  Pointer<Void> lpThreadAttributes,
  Int32 bInheritHandles,
  Uint32 dwCreationFlags,
  Pointer<Void> lpEnvironment,
  Pointer<Utf16> lpCurrentDirectory,
  Pointer<_StartupInfoW> lpStartupInfo,
  Pointer<_ProcessInformation> lpProcessInformation,
);
typedef _CreateProcessWDart = int Function(
  Pointer<Utf16> lpApplicationName,
  Pointer<Utf16> lpCommandLine,
  Pointer<Void> lpProcessAttributes,
  Pointer<Void> lpThreadAttributes,
  int bInheritHandles,
  int dwCreationFlags,
  Pointer<Void> lpEnvironment,
  Pointer<Utf16> lpCurrentDirectory,
  Pointer<_StartupInfoW> lpStartupInfo,
  Pointer<_ProcessInformation> lpProcessInformation,
);

typedef _CloseHandleNative = Int32 Function(IntPtr hObject);
typedef _CloseHandleDart = int Function(int hObject);

final class _Guid extends Struct {
  @Uint32()
  external int data1;
  @Uint16()
  external int data2;
  @Uint16()
  external int data3;
  @Array(8)
  external Array<Uint8> data4;
}

final class _EventDescriptor extends Struct {
  @Uint16()
  external int id;
  @Uint8()
  external int version;
  @Uint8()
  external int channel;
  @Uint8()
  external int level;
  @Uint8()
  external int opcode;
  @Uint16()
  external int task;
  @Uint64()
  external int keyword;
}

typedef _InternetSetCookieWNative = Int32 Function(
  Pointer<Utf16> lpszUrl,
  Pointer<Utf16> lpszCookieName,
  Pointer<Utf16> lpszCookieData,
);
typedef _InternetSetCookieWDart = int Function(
  Pointer<Utf16> lpszUrl,
  Pointer<Utf16> lpszCookieName,
  Pointer<Utf16> lpszCookieData,
);

typedef _InternetGetCookieExWNative = Int32 Function(
  Pointer<Utf16> lpszUrl,
  Pointer<Utf16> lpszCookieName,
  Pointer<Utf16> lpszCookieData,
  Pointer<Uint32> lpdwSize,
  Uint32 dwFlags,
  Pointer<Void> lpReserved,
);
typedef _InternetGetCookieExWDart = int Function(
  Pointer<Utf16> lpszUrl,
  Pointer<Utf16> lpszCookieName,
  Pointer<Utf16> lpszCookieData,
  Pointer<Uint32> lpdwSize,
  int dwFlags,
  Pointer<Void> lpReserved,
);

typedef _GetLastErrorNative = Uint32 Function();
typedef _GetLastErrorDart = int Function();

typedef _EventRegisterNative = Uint32 Function(
  Pointer<_Guid> providerId,
  Pointer<Void> enableCallback,
  Pointer<Void> callbackContext,
  Pointer<Uint64> regHandle,
);
typedef _EventRegisterDart = int Function(
  Pointer<_Guid> providerId,
  Pointer<Void> enableCallback,
  Pointer<Void> callbackContext,
  Pointer<Uint64> regHandle,
);

typedef _EventWriteNative = Uint32 Function(
  Uint64 regHandle,
  Pointer<_EventDescriptor> eventDescriptor,
  Uint32 userDataCount,
  Pointer<Void> userData,
);
typedef _EventWriteDart = int Function(
  int regHandle,
  Pointer<_EventDescriptor> eventDescriptor,
  int userDataCount,
  Pointer<Void> userData,
);

typedef _EventUnregisterNative = Uint32 Function(Uint64 regHandle);
typedef _EventUnregisterDart = int Function(int regHandle);

typedef _RegOpenKeyExWNative = Int32 Function(
  IntPtr hKey,
  Pointer<Utf16> lpSubKey,
  Uint32 ulOptions,
  Uint32 samDesired,
  Pointer<IntPtr> phkResult,
);
typedef _RegOpenKeyExWDart = int Function(
  int hKey,
  Pointer<Utf16> lpSubKey,
  int ulOptions,
  int samDesired,
  Pointer<IntPtr> phkResult,
);

typedef _RegCreateKeyExWNative = Int32 Function(
  IntPtr hKey,
  Pointer<Utf16> lpSubKey,
  Uint32 reserved,
  Pointer<Utf16> lpClass,
  Uint32 dwOptions,
  Uint32 samDesired,
  Pointer<Void> lpSecurityAttributes,
  Pointer<IntPtr> phkResult,
  Pointer<Uint32> lpdwDisposition,
);
typedef _RegCreateKeyExWDart = int Function(
  int hKey,
  Pointer<Utf16> lpSubKey,
  int reserved,
  Pointer<Utf16> lpClass,
  int dwOptions,
  int samDesired,
  Pointer<Void> lpSecurityAttributes,
  Pointer<IntPtr> phkResult,
  Pointer<Uint32> lpdwDisposition,
);

typedef _RegQueryValueExWNative = Int32 Function(
  IntPtr hKey,
  Pointer<Utf16> lpValueName,
  Pointer<Uint32> lpReserved,
  Pointer<Uint32> lpType,
  Pointer<Uint8> lpData,
  Pointer<Uint32> lpcbData,
);
typedef _RegQueryValueExWDart = int Function(
  int hKey,
  Pointer<Utf16> lpValueName,
  Pointer<Uint32> lpReserved,
  Pointer<Uint32> lpType,
  Pointer<Uint8> lpData,
  Pointer<Uint32> lpcbData,
);

typedef _RegSetValueExWNative = Int32 Function(
  IntPtr hKey,
  Pointer<Utf16> lpValueName,
  Uint32 reserved,
  Uint32 dwType,
  Pointer<Uint8> lpData,
  Uint32 cbData,
);
typedef _RegSetValueExWDart = int Function(
  int hKey,
  Pointer<Utf16> lpValueName,
  int reserved,
  int dwType,
  Pointer<Uint8> lpData,
  int cbData,
);

typedef _RegDeleteValueWNative = Int32 Function(
  IntPtr hKey,
  Pointer<Utf16> lpValueName,
);
typedef _RegDeleteValueWDart = int Function(
  int hKey,
  Pointer<Utf16> lpValueName,
);

typedef _RegDeleteTreeWNative = Int32 Function(
  IntPtr hKey,
  Pointer<Utf16> lpSubKey,
);
typedef _RegDeleteTreeWDart = int Function(
  int hKey,
  Pointer<Utf16> lpSubKey,
);

typedef _RegEnumValueWNative = Int32 Function(
  IntPtr hKey,
  Uint32 dwIndex,
  Pointer<Utf16> lpValueName,
  Pointer<Uint32> lpcchValueName,
  Pointer<Uint32> lpReserved,
  Pointer<Uint32> lpType,
  Pointer<Uint8> lpData,
  Pointer<Uint32> lpcbData,
);
typedef _RegEnumValueWDart = int Function(
  int hKey,
  int dwIndex,
  Pointer<Utf16> lpValueName,
  Pointer<Uint32> lpcchValueName,
  Pointer<Uint32> lpReserved,
  Pointer<Uint32> lpType,
  Pointer<Uint8> lpData,
  Pointer<Uint32> lpcbData,
);

typedef _RegCloseKeyNative = Int32 Function(IntPtr hKey);
typedef _RegCloseKeyDart = int Function(int hKey);

typedef _SHChangeNotifyNative = Void Function(
  Int32 wEventId,
  Uint32 uFlags,
  Pointer<Void> dwItem1,
  Pointer<Void> dwItem2,
);
typedef _SHChangeNotifyDart = void Function(
  int wEventId,
  int uFlags,
  Pointer<Void> dwItem1,
  Pointer<Void> dwItem2,
);

class RegistryValueEntry {
  const RegistryValueEntry({
    required this.name,
    required this.type,
    required this.value,
  });

  final String name;
  final int type;
  final Object value;
}

class Win32Bridge {
  Win32Bridge() {
    if (!Platform.isWindows) return;
    _kernel32 = DynamicLibrary.open('kernel32.dll');
    _wininet = DynamicLibrary.open('wininet.dll');
    _advapi32 = DynamicLibrary.open('advapi32.dll');
    _shell32 = DynamicLibrary.open('shell32.dll');

    _getLastError =
        _kernel32.lookupFunction<_GetLastErrorNative, _GetLastErrorDart>(
      'GetLastError',
    );
    _createProcessW =
        _kernel32.lookupFunction<_CreateProcessWNative, _CreateProcessWDart>(
      'CreateProcessW',
    );
    _closeHandle =
        _kernel32.lookupFunction<_CloseHandleNative, _CloseHandleDart>(
      'CloseHandle',
    );
    _internetSetCookieW = _wininet
        .lookupFunction<_InternetSetCookieWNative, _InternetSetCookieWDart>(
      'InternetSetCookieW',
    );
    _internetGetCookieExW = _wininet
        .lookupFunction<_InternetGetCookieExWNative, _InternetGetCookieExWDart>(
      'InternetGetCookieExW',
    );

    _eventRegister =
        _advapi32.lookupFunction<_EventRegisterNative, _EventRegisterDart>(
      'EventRegister',
    );
    _eventWrite = _advapi32.lookupFunction<_EventWriteNative, _EventWriteDart>(
      'EventWrite',
    );
    _eventUnregister =
        _advapi32.lookupFunction<_EventUnregisterNative, _EventUnregisterDart>(
      'EventUnregister',
    );

    _regOpenKeyExW =
        _advapi32.lookupFunction<_RegOpenKeyExWNative, _RegOpenKeyExWDart>(
      'RegOpenKeyExW',
    );
    _regCreateKeyExW =
        _advapi32.lookupFunction<_RegCreateKeyExWNative, _RegCreateKeyExWDart>(
      'RegCreateKeyExW',
    );
    _regQueryValueExW = _advapi32
        .lookupFunction<_RegQueryValueExWNative, _RegQueryValueExWDart>(
      'RegQueryValueExW',
    );
    _regSetValueExW =
        _advapi32.lookupFunction<_RegSetValueExWNative, _RegSetValueExWDart>(
      'RegSetValueExW',
    );
    _regDeleteValueW =
        _advapi32.lookupFunction<_RegDeleteValueWNative, _RegDeleteValueWDart>(
      'RegDeleteValueW',
    );
    _regDeleteTreeW =
        _advapi32.lookupFunction<_RegDeleteTreeWNative, _RegDeleteTreeWDart>(
      'RegDeleteTreeW',
    );
    _regEnumValueW =
        _advapi32.lookupFunction<_RegEnumValueWNative, _RegEnumValueWDart>(
      'RegEnumValueW',
    );
    _regCloseKey =
        _advapi32.lookupFunction<_RegCloseKeyNative, _RegCloseKeyDart>(
      'RegCloseKey',
    );

    _shChangeNotify =
        _shell32.lookupFunction<_SHChangeNotifyNative, _SHChangeNotifyDart>(
      'SHChangeNotify',
    );
  }

  late final DynamicLibrary _kernel32;
  late final DynamicLibrary _wininet;
  late final DynamicLibrary _advapi32;
  late final DynamicLibrary _shell32;

  late final _GetLastErrorDart _getLastError;
  late final _CreateProcessWDart _createProcessW;
  late final _CloseHandleDart _closeHandle;
  late final _InternetSetCookieWDart _internetSetCookieW;
  late final _InternetGetCookieExWDart _internetGetCookieExW;
  late final _EventRegisterDart _eventRegister;
  late final _EventWriteDart _eventWrite;
  late final _EventUnregisterDart _eventUnregister;
  late final _RegOpenKeyExWDart _regOpenKeyExW;
  late final _RegCreateKeyExWDart _regCreateKeyExW;
  late final _RegQueryValueExWDart _regQueryValueExW;
  late final _RegSetValueExWDart _regSetValueExW;
  late final _RegDeleteValueWDart _regDeleteValueW;
  late final _RegDeleteTreeWDart _regDeleteTreeW;
  late final _RegEnumValueWDart _regEnumValueW;
  late final _RegCloseKeyDart _regCloseKey;
  late final _SHChangeNotifyDart _shChangeNotify;

  void setWinInetCookie(String url, String name, String value) {
    if (!Platform.isWindows) return;
    final urlPtr = url.toNativeUtf16();
    final namePtr = name.toNativeUtf16();
    final dataPtr = value.toNativeUtf16();
    try {
      final ok = _internetSetCookieW(urlPtr, namePtr, dataPtr);
      if (ok == 0) {
        final err = _getLastError();
        throw Exception('InternetSetCookieW failed for $url (Win32 error $err)');
      }
    } finally {
      calloc.free(urlPtr);
      calloc.free(namePtr);
      calloc.free(dataPtr);
    }
  }

  String? getWinInetCookies(String url) {
    if (!Platform.isWindows) return null;
    const maxChars = 16384;
    final urlPtr = url.toNativeUtf16();
    final bufPtr = calloc<Uint16>(maxChars).cast<Utf16>();
    final sizePtr = calloc<Uint32>()..value = maxChars;
    try {
      final ok = _internetGetCookieExW(
        urlPtr,
        nullptr,
        bufPtr,
        sizePtr,
        _internetCookieHttponly,
        nullptr,
      );
      if (ok == 0) return null;
      return bufPtr.toDartString();
    } finally {
      calloc.free(urlPtr);
      calloc.free(bufPtr);
      calloc.free(sizePtr);
    }
  }

  /// Triggers the Windows WebClient (WebDAV) service via ETW without admin rights.
  bool triggerWebClientEtw() {
    if (!Platform.isWindows) return false;
    final guidPtr = calloc<_Guid>();
    final handlePtr = calloc<Uint64>();
    final descPtr = calloc<_EventDescriptor>();
    try {
      guidPtr.ref
        ..data1 = 0x22B6D684
        ..data2 = 0xFA63
        ..data3 = 0x4578;
      const bytes = [0x87, 0xC9, 0xEF, 0xFC, 0xBE, 0x66, 0x43, 0xC7];
      for (var i = 0; i < 8; i++) {
        guidPtr.ref.data4[i] = bytes[i];
      }

      descPtr.ref
        ..id = 1
        ..version = 0
        ..channel = 0
        ..level = 4
        ..opcode = 0
        ..task = 0
        ..keyword = 0;

      final regResult = _eventRegister(guidPtr, nullptr, nullptr, handlePtr);
      if (regResult != 0) return false;
      final handle = handlePtr.value;
      final writeResult = _eventWrite(handle, descPtr, 0, nullptr);
      _eventUnregister(handle);
      return writeResult == 0;
    } finally {
      calloc.free(guidPtr);
      calloc.free(handlePtr);
      calloc.free(descPtr);
    }
  }

  void refreshExplorer() {
    if (!Platform.isWindows) return;
    _shChangeNotify(_shcneAssocChanged, _shcnfIdList, nullptr, nullptr);
  }

  int? readDword(int rootHive, String subKey, String valueName) {
    if (!Platform.isWindows) return null;
    final keyPtr = subKey.toNativeUtf16();
    final valPtr = valueName.toNativeUtf16();
    final hKeyPtr = calloc<IntPtr>();
    final typePtr = calloc<Uint32>();
    final dataPtr = calloc<Uint32>();
    final sizePtr = calloc<Uint32>()..value = 4;
    try {
      if (_regOpenKeyExW(rootHive, keyPtr, 0, _keyRead, hKeyPtr) !=
          _errorSuccess) {
        return null;
      }
      try {
        final res = _regQueryValueExW(
          hKeyPtr.value,
          valPtr,
          nullptr,
          typePtr,
          dataPtr.cast<Uint8>(),
          sizePtr,
        );
        if (res == _errorSuccess && typePtr.value == _regDword) {
          return dataPtr.value;
        }
        return null;
      } finally {
        _regCloseKey(hKeyPtr.value);
      }
    } finally {
      calloc.free(keyPtr);
      calloc.free(valPtr);
      calloc.free(hKeyPtr);
      calloc.free(typePtr);
      calloc.free(dataPtr);
      calloc.free(sizePtr);
    }
  }

  String? readString(int rootHive, String subKey, String? valueName) {
    if (!Platform.isWindows) return null;
    final keyPtr = subKey.toNativeUtf16();
    final valPtr = valueName == null ? nullptr : valueName.toNativeUtf16();
    final hKeyPtr = calloc<IntPtr>();
    final typePtr = calloc<Uint32>();
    final sizePtr = calloc<Uint32>()..value = 0;
    try {
      if (_regOpenKeyExW(rootHive, keyPtr, 0, _keyRead, hKeyPtr) !=
          _errorSuccess) {
        return null;
      }
      try {
        final probe = _regQueryValueExW(
          hKeyPtr.value,
          valPtr,
          nullptr,
          typePtr,
          nullptr,
          sizePtr,
        );
        if (probe != _errorSuccess || sizePtr.value == 0) return null;
        final bufBytes = sizePtr.value + 4;
        final buf = calloc<Uint8>(bufBytes);
        try {
          final res = _regQueryValueExW(
            hKeyPtr.value,
            valPtr,
            nullptr,
            typePtr,
            buf,
            sizePtr,
          );
          if (res == _errorSuccess && typePtr.value == _regSz) {
            return buf.cast<Utf16>().toDartString();
          }
          return null;
        } finally {
          calloc.free(buf);
        }
      } finally {
        _regCloseKey(hKeyPtr.value);
      }
    } finally {
      calloc.free(keyPtr);
      if (valPtr != nullptr) calloc.free(valPtr);
      calloc.free(hKeyPtr);
      calloc.free(typePtr);
      calloc.free(sizePtr);
    }
  }

  bool writeDword(int rootHive, String subKey, String valueName, int value) {
    if (!Platform.isWindows) return false;
    final keyPtr = subKey.toNativeUtf16();
    final valPtr = valueName.toNativeUtf16();
    final hKeyPtr = calloc<IntPtr>();
    final dataPtr = calloc<Uint32>()..value = value;
    try {
      if (_regCreateKeyExW(
            rootHive,
            keyPtr,
            0,
            nullptr,
            0,
            _keyWrite,
            nullptr,
            hKeyPtr,
            nullptr,
          ) !=
          _errorSuccess) {
        return false;
      }
      try {
        return _regSetValueExW(
              hKeyPtr.value,
              valPtr,
              0,
              _regDword,
              dataPtr.cast<Uint8>(),
              4,
            ) ==
            _errorSuccess;
      } finally {
        _regCloseKey(hKeyPtr.value);
      }
    } finally {
      calloc.free(keyPtr);
      calloc.free(valPtr);
      calloc.free(hKeyPtr);
      calloc.free(dataPtr);
    }
  }

  /// Writes a REG_SZ value. Pass `valueName == null` to set the `(Default)` `@` value.
  bool writeString(
    int rootHive,
    String subKey,
    String? valueName,
    String value,
  ) {
    if (!Platform.isWindows) return false;
    final keyPtr = subKey.toNativeUtf16();
    final valPtr = valueName == null ? nullptr : valueName.toNativeUtf16();
    final dataPtr = value.toNativeUtf16();
    final hKeyPtr = calloc<IntPtr>();
    try {
      if (_regCreateKeyExW(
            rootHive,
            keyPtr,
            0,
            nullptr,
            0,
            _keyWrite,
            nullptr,
            hKeyPtr,
            nullptr,
          ) !=
          _errorSuccess) {
        return false;
      }
      try {
        final byteLen = (value.length + 1) * 2;
        return _regSetValueExW(
              hKeyPtr.value,
              valPtr,
              0,
              _regSz,
              dataPtr.cast<Uint8>(),
              byteLen,
            ) ==
            _errorSuccess;
      } finally {
        _regCloseKey(hKeyPtr.value);
      }
    } finally {
      calloc.free(keyPtr);
      if (valPtr != nullptr) calloc.free(valPtr);
      calloc.free(dataPtr);
      calloc.free(hKeyPtr);
    }
  }

  bool deleteValue(int rootHive, String subKey, String valueName) {
    if (!Platform.isWindows) return false;
    final keyPtr = subKey.toNativeUtf16();
    final valPtr = valueName.toNativeUtf16();
    final hKeyPtr = calloc<IntPtr>();
    try {
      if (_regOpenKeyExW(rootHive, keyPtr, 0, _keyAllAccess, hKeyPtr) !=
          _errorSuccess) {
        return false;
      }
      try {
        return _regDeleteValueW(hKeyPtr.value, valPtr) == _errorSuccess;
      } finally {
        _regCloseKey(hKeyPtr.value);
      }
    } finally {
      calloc.free(keyPtr);
      calloc.free(valPtr);
      calloc.free(hKeyPtr);
    }
  }

  bool deleteKeyTree(int rootHive, String subKey) {
    if (!Platform.isWindows) return false;
    final keyPtr = subKey.toNativeUtf16();
    try {
      return _regDeleteTreeW(rootHive, keyPtr) == _errorSuccess;
    } finally {
      calloc.free(keyPtr);
    }
  }

  List<RegistryValueEntry> enumValues(int rootHive, String subKey) {
    if (!Platform.isWindows) return const [];
    final results = <RegistryValueEntry>[];
    final keyPtr = subKey.toNativeUtf16();
    final hKeyPtr = calloc<IntPtr>();
    try {
      if (_regOpenKeyExW(rootHive, keyPtr, 0, _keyRead, hKeyPtr) !=
          _errorSuccess) {
        return results;
      }
      try {
        var index = 0;
        const maxNameChars = 512;
        const maxDataBytes = 32768;
        final nameBuf = calloc<Uint16>(maxNameChars).cast<Utf16>();
        final nameLenPtr = calloc<Uint32>();
        final typePtr = calloc<Uint32>();
        final dataBuf = calloc<Uint8>(maxDataBytes);
        final dataLenPtr = calloc<Uint32>();
        try {
          while (true) {
            nameLenPtr.value = maxNameChars;
            dataLenPtr.value = maxDataBytes;
            final res = _regEnumValueW(
              hKeyPtr.value,
              index,
              nameBuf,
              nameLenPtr,
              nullptr,
              typePtr,
              dataBuf,
              dataLenPtr,
            );
            if (res == _errorNoMoreItems) break;
            if (res == _errorSuccess) {
              final name = nameBuf.toDartString();
              if (typePtr.value == _regDword && dataLenPtr.value >= 4) {
                results.add(
                  RegistryValueEntry(
                    name: name,
                    type: _regDword,
                    value: dataBuf.cast<Uint32>().value,
                  ),
                );
              } else if (typePtr.value == _regSz) {
                results.add(
                  RegistryValueEntry(
                    name: name,
                    type: _regSz,
                    value: dataBuf.cast<Utf16>().toDartString(),
                  ),
                );
              }
            }
            index++;
          }
        } finally {
          calloc.free(nameBuf);
          calloc.free(nameLenPtr);
          calloc.free(typePtr);
          calloc.free(dataBuf);
          calloc.free(dataLenPtr);
        }
      } finally {
        _regCloseKey(hKeyPtr.value);
      }
    } finally {
      calloc.free(keyPtr);
      calloc.free(hKeyPtr);
    }
    return results;
  }

  /// Resolves the bundled `mCloud.ico` into a stable AppData path so Explorer
  /// can load the drive icon reliably even if launched from different directories.
  String? resolveBundledDriveIconPath() {
    if (!Platform.isWindows) return null;

    final exeDir = File(Platform.resolvedExecutable).parent.path;
    final candidates = [
      '$exeDir\\data\\flutter_assets\\assets\\icons\\mCloud.ico',
      '${Directory.current.path}\\assets\\icons\\mCloud.ico',
    ];

    String? sourcePath;
    for (final c in candidates) {
      if (File(c).existsSync()) {
        sourcePath = c;
        break;
      }
    }
    if (sourcePath == null) return null;

    final localAppData = Platform.environment['LOCALAPPDATA'] ?? exeDir;
    final stableDir = Directory('$localAppData\\mCloudAgent');
    if (!stableDir.existsSync()) {
      stableDir.createSync(recursive: true);
    }
    final stableIcon = '${stableDir.path}\\mCloud.ico';
    try {
      File(sourcePath).copySync(stableIcon);
      return stableIcon;
    } catch (_) {
      return sourcePath;
    }
  }

  /// Dynamically sets the Windows Explorer DriveIcons registry key for [driveLetter].
  ///
  /// Windows 10/11 File Explorer reads `HKCU\Software\Classes\Applications\explorer.exe\Drives\<Letter>\DefaultIcon`
  /// for standard (non-admin) users, and `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\DriveIcons\<Letter>\DefaultIcon`
  /// when running elevated. Both are updated cleanly here.
  String setMappedDriveIcon(String driveLetter, String iconPath) {
    if (!Platform.isWindows || driveLetter.isEmpty || iconPath.isEmpty) {
      return 'Skipped';
    }
    final letter = driveLetter.trim().toUpperCase()[0];
    final explorerDrivesSubKey =
        'Software\\Classes\\Applications\\explorer.exe\\Drives\\$letter\\DefaultIcon';
    final driveIconsSubKey =
        'SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Explorer\\DriveIcons\\$letter\\DefaultIcon';

    final hkcuExplorerOk =
        writeString(_hkeyCurrentUser, explorerDrivesSubKey, null, iconPath);
    final hklmOk = writeString(_hkeyLocalMachine, driveIconsSubKey, null, iconPath);
    // Clean up legacy HKCU DriveIcons path if previously written
    deleteKeyTree(
      _hkeyCurrentUser,
      'SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Explorer\\DriveIcons\\$letter',
    );
    refreshDriveInExplorer(letter);

    if (hklmOk && hkcuExplorerOk) return 'Applied (HKLM + HKCU Explorer)';
    if (hklmOk) return 'Applied (HKLM)';
    if (hkcuExplorerOk) return 'Applied (HKCU Explorer)';
    return 'Failed';
  }

  /// Removes custom Explorer drive icon keys when unmapped or drive letter changed.
  void removeMappedDriveIcon(String driveLetter) {
    if (!Platform.isWindows || driveLetter.isEmpty) return;
    final letter = driveLetter.trim().toUpperCase()[0];
    deleteKeyTree(
      _hkeyCurrentUser,
      'Software\\Classes\\Applications\\explorer.exe\\Drives\\$letter',
    );
    deleteKeyTree(
      _hkeyCurrentUser,
      'SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Explorer\\DriveIcons\\$letter',
    );
    deleteKeyTree(
      _hkeyLocalMachine,
      'SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Explorer\\DriveIcons\\$letter',
    );
    refreshDriveInExplorer(letter);
  }

  void refreshDriveInExplorer(String driveLetter) {
    if (!Platform.isWindows) return;
    refreshExplorer();
    final letter = driveLetter.trim().toUpperCase()[0];
    final pathPtr = '$letter:\\'.toNativeUtf16();
    try {
      // SHCNE_UPDATEDIR = 0x00001000, SHCNF_PATHW = 0x0005
      _shChangeNotify(0x00001000, 0x0005, pathPtr.cast<Void>(), nullptr);
    } finally {
      calloc.free(pathPtr);
    }
  }

  bool isSharePointHostTrusted(String subPrefix) {
    final securityHklmOnly = readDword(
      _hkeyLocalMachine,
      r'Software\Policies\Microsoft\Windows\CurrentVersion\Internet Settings',
      'Security_HKLM_only',
    );
    final paths = <(int, String)>[
      if (securityHklmOnly != 1)
        (
          _hkeyCurrentUser,
          'Software\\Microsoft\\Windows\\CurrentVersion\\Internet Settings\\ZoneMap\\Domains\\sharepoint.com\\$subPrefix',
        ),
      if (securityHklmOnly != 1)
        (
          _hkeyCurrentUser,
          'Software\\Policies\\Microsoft\\Windows\\CurrentVersion\\Internet Settings\\ZoneMap\\Domains\\sharepoint.com\\$subPrefix',
        ),
      (
        _hkeyLocalMachine,
        'Software\\Microsoft\\Windows\\CurrentVersion\\Internet Settings\\ZoneMap\\Domains\\sharepoint.com\\$subPrefix',
      ),
      (
        _hkeyLocalMachine,
        'Software\\Policies\\Microsoft\\Windows\\CurrentVersion\\Internet Settings\\ZoneMap\\Domains\\sharepoint.com\\$subPrefix',
      ),
    ];

    for (final (hive, path) in paths) {
      final v = readDword(hive, path, 'https');
      if (v == 1 || v == 2) return true;
    }
    return false;
  }

  List<String> ensureTrustedSites(String normalizedTenant) {
    final actions = <String>[];
    if (normalizedTenant.isEmpty) return actions;

    if (!isSharePointHostTrusted(normalizedTenant)) {
      final ok = writeDword(
        _hkeyCurrentUser,
        'Software\\Microsoft\\Windows\\CurrentVersion\\Internet Settings\\ZoneMap\\Domains\\sharepoint.com\\$normalizedTenant',
        'https',
        2,
      );
      actions.add(
        ok
            ? 'Added $normalizedTenant.sharepoint.com to Trusted Sites'
            : 'Failed to add $normalizedTenant.sharepoint.com to Trusted Sites',
      );
    }

    // Prevent WebDAV copy/paste security warnings
    writeDword(
      _hkeyCurrentUser,
      'Software\\Microsoft\\Windows\\CurrentVersion\\Internet Settings\\ZoneMap\\Domains\\sharepoint.com@SSL\\$normalizedTenant',
      'file',
      1,
    );
    return actions;
  }

  bool disableIeAutoProxy() {
    const path =
        r'Software\Microsoft\Windows\CurrentVersion\Internet Settings';
    final current = readDword(_hkeyCurrentUser, path, 'AutoDetect');
    if (current == 0) return false;
    return writeDword(_hkeyCurrentUser, path, 'AutoDetect', 0);
  }

  void setDriveLabel(String driveLetter, String webDavPath, String label) {
    if (label.trim().isEmpty) return;
    final regUrl =
        webDavPath.replaceAll(RegExp(r'\\+$'), '').replaceAll(r'\', '#');
    final candidates = <String>{
      regUrl,
      regUrl.replaceAll('DavWWWRoot#', ''),
    };
    for (final url in candidates) {
      final regPath =
          'Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\MountPoints2\\$url';
      writeString(_hkeyCurrentUser, regPath, '_CommentFromDesktopINI', '');
      writeString(_hkeyCurrentUser, regPath, '_LabelFromDesktopINI', '');
      writeString(_hkeyCurrentUser, regPath, '_LabelFromReg', label);
    }
    refreshExplorer();
  }

  bool setRunAtStartup(bool enabled, {bool minimized = true}) {
    const runKey = r'Software\Microsoft\Windows\CurrentVersion\Run';
    const valueName = 'mCloudAgent';
    if (!enabled) {
      return deleteValue(_hkeyCurrentUser, runKey, valueName);
    }
    final exe = Platform.resolvedExecutable;
    final cmd = minimized ? '"$exe" --minimized' : '"$exe"';
    return writeString(_hkeyCurrentUser, runKey, valueName, cmd);
  }

  bool isRunAtStartupEnabled() {
    const runKey = r'Software\Microsoft\Windows\CurrentVersion\Run';
    return readString(_hkeyCurrentUser, runKey, 'mCloudAgent') != null;
  }

  ({Map<String, dynamic> overrides, List<String> descriptions})
      readEnterprisePolicyOverrides() {
    const policySubKeys = [
      r'Software\Policies\mCloud\mCloudAgent',
      r'Software\Policies\Lieben\mCloudMapper',
    ];
    final overrides = <String, dynamic>{};
    final descriptions = <String>[];

    for (final policySubKey in policySubKeys) {
      for (final (hiveName, hive) in [
        ('HKCU', _hkeyCurrentUser),
        ('HKLM', _hkeyLocalMachine),
      ]) {
        final entries = enumValues(hive, policySubKey);
        for (final entry in entries) {
          overrides[entry.name] = entry.value;
          descriptions.add(
            "${entry.name} = '${entry.value}' <- $hiveName policy",
          );
        }
      }
    }

    return (overrides: overrides, descriptions: descriptions);
  }

  /// Launches a standalone executable detached with no console window flash.
  bool launchDetachedHidden(String exePath, String argumentsLine) {
    if (!Platform.isWindows) return false;
    final cmdLine = '"$exePath" $argumentsLine';
    final appPtr = exePath.toNativeUtf16();
    final cmdPtr = cmdLine.toNativeUtf16();
    final siPtr = calloc<_StartupInfoW>();
    final piPtr = calloc<_ProcessInformation>();
    try {
      siPtr.ref.cb = sizeOf<_StartupInfoW>();
      final ok = _createProcessW(
        appPtr,
        cmdPtr,
        nullptr,
        nullptr,
        0,
        _createNoWindow | _detachedProcess,
        nullptr,
        nullptr,
        siPtr,
        piPtr,
      );
      if (ok != 0) {
        _closeHandle(piPtr.ref.hThread);
        _closeHandle(piPtr.ref.hProcess);
        return true;
      }
      return false;
    } finally {
      calloc.free(appPtr);
      calloc.free(cmdPtr);
      calloc.free(siPtr);
      calloc.free(piPtr);
    }
  }
}
