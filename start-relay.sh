#!/bin/bash

set -e

if [[ $SOURCE_URL == file://* ]]; then
   export FFMPEG_INPUT_ARGS="$FFMPEG_INPUT_ARGS -re -stream_loop -1"
fi

if [[ $SOURCE_URL == rtsp://* ]] && [ "$FORCE_FFMPEG_SOURCE" == "false" ]; then
   echo "Starting rtsp proxy from $SOURCE_URL to rtsp://0.0.0.0:8554/$STREAM_NAME..."
   # MediaMTX pulls the source itself.
   cat > /tmp/proxy.yml <<EOF
$(sed '/^paths:/,$d' /etc/mediamtx.yml)
paths:
  $STREAM_NAME:
    source: $SOURCE_URL
    rtspTransport: tcp
EOF
   exec mediamtx /tmp/proxy.yml

else

   if [ "$SOURCE_URL" != "" ]; then
      echo "Starting rtsp server..."
      mediamtx /etc/mediamtx.yml &
      SERVER=$!
      sleep 2

      echo "Start relaying from $SOURCE_URL to rtsp://0.0.0.0:8554/$STREAM_NAME"
      # Without the server the container stops, so that its restart policy can act.
      while kill -0 $SERVER 2>/dev/null; do
         set -x
         # Keep going when ffmpeg stops, so that the stream is started again.
         ffmpeg $FFMPEG_INPUT_ARGS -i $SOURCE_URL $FFMPEG_OUTPUT_ARGS -f rtsp -rtsp_transport tcp rtsp://127.0.0.1:8554/$STREAM_NAME || true
         set +x
         echo "Reconnecting..."
         sleep 1
      done
      echo "The rtsp server stopped."
      exit 1
   else
      echo "Won't restream a source feed to the server because SOURCE_URL was not defined"
      echo "Starting rtsp server. You can publish feeds to it (ex.: ffmpeg -i somesource.mjpg -c copy -f rtsp rtsp://localhost:8554/myfeed)"
      exec mediamtx /etc/mediamtx.yml
   fi
fi
