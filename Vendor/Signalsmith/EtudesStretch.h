#ifndef ETUDES_STRETCH_H
#define ETUDES_STRETCH_H
#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

// Planar Float32 buffers live only for the call. One handle per stream.
typedef struct ETStretch ETStretch;
typedef float * _Nonnull const * _Nonnull ETChannels;

ETStretch * _Nullable ETStretchCreate(int channels, double sampleRate);
void ETStretchDestroy(ETStretch * _Nonnull stretch);
int ETStretchLookAhead(ETStretch * _Nonnull stretch, float speed);
bool ETStretchSeek(ETStretch * _Nonnull stretch, ETChannels input, int frames);
bool ETStretchProcess(ETStretch * _Nonnull stretch, ETChannels input, int frames,
                      ETChannels output, int outputFrames);
bool ETStretchFlush(ETStretch * _Nonnull stretch, ETChannels output, int frames, float speed);

#ifdef __cplusplus
}
#endif
#endif
