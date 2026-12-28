#!/bin/sh
# Builds a small ffmpeg.exe and ffprobe.exe for Windows on Linux: sound only, under the LGPL 2.1 or later.
#
#   build_ffmpeg.sh <folder with the sources> <output folder>
#
# The sources are official releases, each in its own folder:
#   ffmpeg  https://github.com/FFmpeg/FFmpeg   tag n8.1.4
#   opus    https://github.com/xiph/opus       tag v1.6.1
#   ogg     https://github.com/xiph/ogg        tag v1.3.6
#   vorbis  https://github.com/xiph/vorbis     tag v1.3.7
#   zlib    https://github.com/madler/zlib     tag v1.3.2 (for covers in PNG)
#   lame    lame-3.100.tar.gz, SHA-256 ddfe36cab873794038ae2c1210557ad34857a4b6bdc515785d1da9e175b1da1e
set -e
src=$(realpath "$1"); mkdir -p "$2"; out=$(realpath "$2")
lib=$out/lib-win64; host=x86_64-w64-mingw32; jobs=$(nproc)
export CFLAGS="-O2" PKG_CONFIG_LIBDIR="$lib/lib/pkgconfig" PKG_CONFIG_PATH=
common="--host=$host --prefix=$lib --enable-static --disable-shared"

built() { [ -e "$lib/.$1" ]; }
if ! built zlib; then (cd "$src/zlib"; make -f win32/Makefile.gcc PREFIX=$host- BINARY_PATH="$lib/bin" INCLUDE_PATH="$lib/include" LIBRARY_PATH="$lib/lib" install); touch "$lib/.zlib"; fi
if ! built ogg; then (cd "$src/ogg"; [ -x configure ] || ./autogen.sh; ./configure $common; make -j$jobs install); touch "$lib/.ogg"; fi
if ! built vorbis; then
  (cd "$src/vorbis"; [ -x configure ] || ./autogen.sh; ./configure $common --with-ogg="$lib" --disable-oggtest --disable-examples --disable-docs; make -j$jobs install); touch "$lib/.vorbis"
fi
if ! built opus; then
  # Without autogen.sh, which would download the data of parts that are not used here.
  (cd "$src/opus"; [ -x configure ] || autoreconf -isf; ./configure $common --disable-doc --disable-extra-programs --disable-deep-plc --disable-dred --disable-osce; make -j$jobs install); touch "$lib/.opus"
fi
if ! built lame; then
  (cd "$src/lame-3.100"; sed -i '/lame_init_old/d' include/libmp3lame.sym; ./configure $common --disable-frontend --disable-decoder --enable-nasm; make -j$jobs install); touch "$lib/.lame"
fi

demuxers=aac,ac3,aiff,amr,amrnb,amrwb,ape,asf,asf_o,au,avi,caf,dsf,dts,eac3,ffmetadata,flac,flv,gsm,iff,loas,matroska,mov,mp3,mpegps,mpegts,mpc,mpc8,ogg,pcm_f32le,pcm_s16le,rm,tak,tta,voc,w64,wav,wv,xwma
muxers=adts,aiff,asf,caf,ffmetadata,flac,hash,ipod,matroska_audio,md5,mov,mp2,mp3,mp4,null,oga,ogg,opus,pcm_f32le,pcm_s16le,streamhash,tta,wav,wv,matroska,tgp
decoders=aac,aac_latm,ac3,adpcm_ima_qt,adpcm_ima_wav,adpcm_ms,adpcm_g726,alac,als,amrnb,amrwb,ape,atrac3,atrac3p,bmp,cook,dca,dsd_lsbf,dsd_lsbf_planar,dsd_msbf,dsd_msbf_planar,eac3,flac,gif,gsm,gsm_ms,mjpeg,mlp,mp1,mp1float,mp2,mp2float,mp3,mp3adu,mp3adufloat,mp3float,mp3on4,mp3on4float,mpc7,mpc8,nellymoser,opus,pcm_alaw,pcm_f32be,pcm_f32le,pcm_f64le,pcm_mulaw,pcm_s16be,pcm_s16le,pcm_s24be,pcm_s24le,pcm_s32be,pcm_s32le,pcm_s8,pcm_u8,png,ra_144,ra_288,ralf,shorten,sipr,speex,tak,truehd,truespeech,tta,vorbis,wavpack,wmalossless,wmapro,wmav1,wmav2,wmavoice
encoders=aac,alac,flac,libmp3lame,libopus,libvorbis,pcm_f32le,pcm_s16le,pcm_s24le,wmav2
parsers=aac,aac_latm,ac3,amr,cook,dca,flac,gsm,mjpeg,mlp,mpegaudio,opus,png,sipr,tak,vorbis
filters=acompressor,acrossfade,adelay,aformat,afade,agate,alimiter,amerge,amix,anull,anullsink,anullsrc,apad,aresample,asetnsamples,asetpts,asplit,astats,atempo,atrim,channelmap,channelsplit,concat,dynaudnorm,ebur128,highpass,loudnorm,lowpass,pan,replaygain,silencedetect,silenceremove,volume,volumedetect
bsfs=aac_adtstoasc,extract_extradata,null,opus_metadata

mkdir -p "$out/build-ffmpeg"; cd "$out/build-ffmpeg"
"$src/ffmpeg/configure" --prefix="$out/ffmpeg" --arch=x86_64 --target-os=mingw32 --cross-prefix=$host- --pkg-config=pkg-config --pkg-config-flags=--static \
  --extra-cflags="-I$lib/include -O2" --extra-ldflags="-L$lib/lib -static -static-libgcc" --extra-version=murattib \
  --disable-everything --disable-autodetect --disable-doc --disable-debug --disable-network --disable-avdevice --disable-swscale --disable-ffplay \
  --enable-w32threads --enable-libmp3lame --enable-libopus --enable-libvorbis --enable-zlib --enable-protocol=file,pipe \
  --enable-demuxer=$demuxers --enable-muxer=$muxers --enable-decoder=$decoders --enable-encoder=$encoders --enable-parser=$parsers --enable-filter=$filters --enable-bsf=$bsfs
make -j$jobs
make install
$host-strip "$out/ffmpeg/bin/ffmpeg.exe" "$out/ffmpeg/bin/ffprobe.exe"
ls -la "$out/ffmpeg/bin"
