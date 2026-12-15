import 'dart:typed_data';

import 'package:material_ui/material_ui.dart' show immutable;

/// A short mono Opus recording, kept as raw packets so it can be wrapped in
/// the file type each platform plays: Ogg (Android, web) or CAF (iOS).
@immutable
class OpusClip {
  const OpusClip({required this.preSkip, required this.packets});

  /// Samples (at 48 kHz) the decoder drops at the start.
  final int preSkip;
  final List<Uint8List> packets;

  /// Samples (at 48 kHz) in [packet], from its TOC byte (RFC 6716, 3.1).
  static int samplesIn(Uint8List packet) {
    final toc = packet[0];
    final config = toc >> 3;
    final int frame;
    if (config < 12) {
      frame = const [480, 960, 1920, 2880][config % 4]; // SILK
    } else if (config < 16) {
      frame = const [480, 960][config % 2]; // hybrid
    } else {
      frame = const [120, 240, 480, 960][config % 4]; // CELT
    }
    final frames = switch (toc & 3) {
      0 => 1,
      1 || 2 => 2,
      _ => packet[1] & 0x3F,
    };
    return frame * frames;
  }

  int get totalSamples =>
      packets.fold(0, (sum, packet) => sum + samplesIn(packet));
}

/// Builds playable files from an [OpusClip].
abstract final class OpusFiles {
  static const _inputRate = 16000;

  /// An Ogg Opus file (RFC 7845).
  static Uint8List ogg(OpusClip clip, {int serial = 0x51484157}) {
    final out = BytesBuilder(copy: false);
    final headBytes = Uint8List(19)..setRange(0, 8, 'OpusHead'.codeUnits);
    ByteData.sublistView(headBytes)
      ..setUint8(8, 1) // version
      ..setUint8(9, 1) // mono
      ..setUint16(10, clip.preSkip, Endian.little)
      ..setUint32(12, _inputRate, Endian.little)
      ..setInt16(16, 0, Endian.little)
      ..setUint8(18, 0); // channel mapping family 0
    const vendor = 'mushaf-albirr';
    final tags = BytesBuilder()
      ..add('OpusTags'.codeUnits)
      ..add(_le32(vendor.length))
      ..add(vendor.codeUnits)
      ..add(_le32(0));

    var sequence = 0;
    void page(List<Uint8List> packets, int granule, int type) {
      final lacing = <int>[];
      for (final p in packets) {
        var left = p.length;
        while (left >= 255) {
          lacing.add(255);
          left -= 255;
        }
        lacing.add(left);
      }
      final header = ByteData(27 + lacing.length);
      final bytes = header.buffer.asUint8List()
        ..setRange(0, 4, 'OggS'.codeUnits);
      header
        ..setUint8(4, 0)
        ..setUint8(5, type)
        ..setInt64(6, granule, Endian.little)
        ..setUint32(14, serial, Endian.little)
        ..setUint32(18, sequence++, Endian.little)
        ..setUint32(22, 0, Endian.little)
        ..setUint8(26, lacing.length);
      bytes.setRange(27, 27 + lacing.length, lacing);
      final body = BytesBuilder(copy: false);
      for (final p in packets) {
        body.add(p);
      }
      final page =
          (BytesBuilder(copy: false)
                ..add(bytes)
                ..add(body.takeBytes()))
              .takeBytes();
      ByteData.sublistView(page).setUint32(22, _oggCrc(page), Endian.little);
      out.add(page);
    }

    page([headBytes], 0, 0x02);
    page([tags.takeBytes()], 0, 0x00);
    // Audio: up to 255 lacing values per page.
    var granule = 0;
    var batch = <Uint8List>[];
    var lacingCount = 0;
    for (var i = 0; i < clip.packets.length; i++) {
      final p = clip.packets[i];
      final need = p.length ~/ 255 + 1;
      if (lacingCount + need > 255) {
        page(batch, granule, 0x00);
        batch = [];
        lacingCount = 0;
      }
      batch.add(p);
      lacingCount += need;
      granule += OpusClip.samplesIn(p);
    }
    page(batch, granule, 0x04); // end of stream
    return out.takeBytes();
  }

  /// A Core Audio Format file holding Opus (played by iOS / macOS).
  static Uint8List caf(OpusClip clip) {
    final out = BytesBuilder(copy: false)
      ..add('caff'.codeUnits)
      ..add([0, 1, 0, 0]);

    void chunk(String type, Uint8List body) {
      final size = ByteData(8)..setInt64(0, body.length);
      out
        ..add(type.codeUnits)
        ..add(size.buffer.asUint8List())
        ..add(body);
    }

    final frames = clip.packets.map(OpusClip.samplesIn).toList();
    final constant = frames.every((f) => f == frames.first);
    final desc = ByteData(32)
      ..setFloat64(0, 48000)
      ..setUint32(8, 0x6F707573) // 'opus'
      ..setUint32(12, 0)
      ..setUint32(16, 0)
      ..setUint32(20, constant ? frames.first : 0)
      ..setUint32(24, 1)
      ..setUint32(28, 0);
    chunk('desc', desc.buffer.asUint8List());

    final chan = ByteData(12)..setUint32(0, 0x00640001); // mono
    chunk('chan', chan.buffer.asUint8List());

    final total = frames.fold(0, (a, b) => a + b);
    final pakt = BytesBuilder();
    final head = ByteData(24)
      ..setInt64(0, clip.packets.length)
      ..setInt64(8, total - clip.preSkip)
      ..setInt32(16, clip.preSkip)
      ..setInt32(20, 0);
    pakt.add(head.buffer.asUint8List());
    for (var i = 0; i < clip.packets.length; i++) {
      pakt.add(_varint(clip.packets[i].length));
      if (!constant) pakt.add(_varint(frames[i]));
    }
    chunk('pakt', pakt.takeBytes());

    final data = BytesBuilder(copy: false)..add([0, 0, 0, 0]); // edit count
    for (final p in clip.packets) {
      data.add(p);
    }
    chunk('data', data.takeBytes());
    return out.takeBytes();
  }

  static Uint8List _le32(int v) =>
      (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List();

  /// Big-endian base-128 number, as used in the CAF packet table.
  static List<int> _varint(int value) {
    final bytes = <int>[value & 0x7F];
    var v = value >> 7;
    while (v > 0) {
      bytes.insert(0, (v & 0x7F) | 0x80);
      v >>= 7;
    }
    return bytes;
  }

  static final List<int> _crcTable = List.generate(256, (i) {
    var r = i << 24;
    for (var k = 0; k < 8; k++) {
      r = (r & 0x80000000) != 0 ? ((r << 1) ^ 0x04C11DB7) : (r << 1);
      r &= 0xFFFFFFFF;
    }
    return r;
  });

  static int _oggCrc(Uint8List data) {
    var crc = 0;
    for (final b in data) {
      crc = ((crc << 8) & 0xFFFFFFFF) ^ _crcTable[((crc >> 24) & 0xFF) ^ b];
    }
    return crc;
  }
}
