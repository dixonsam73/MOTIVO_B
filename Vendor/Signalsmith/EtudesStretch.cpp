#include "EtudesStretch.h"
// Upstream narrows its random seed and FFT interval to 32 bits. The seed
// below and intervals at our supported sample rates both fit.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wshorten-64-to-32"
#include "signalsmith-stretch.h"
#pragma clang diagnostic pop

// Signalsmith-Audio/signalsmith-stretch 1.3.2 and Signalsmith-Audio/linear.
// The MIT notices ship in the two Signalsmith-*-LICENSE.txt resources.
struct ETStretch {
    signalsmith::stretch::SignalsmithStretch<float> processor{923};
    ETStretch(int channels, double sampleRate) {
        processor.presetDefault(channels, static_cast<float>(sampleRate));
    }
};

// Never unwind C++ exceptions into Swift. A failed operation abandons the
// stream and lets the native player take over at the current source position.
ETStretch *ETStretchCreate(int channels, double sampleRate) {
    try { return new ETStretch(channels, sampleRate); }
    catch (...) { return nullptr; }
}

void ETStretchDestroy(ETStretch *stretch) {
    delete stretch;
}

int ETStretchLookAhead(ETStretch *stretch, float speed) {
    return stretch->processor.outputSeekLength(speed);
}

bool ETStretchSeek(ETStretch *stretch, ETChannels input, int frames) {
    try { stretch->processor.outputSeek(input, frames); return true; }
    catch (...) { return false; }
}

bool ETStretchProcess(ETStretch *stretch, ETChannels input, int frames,
                      ETChannels output, int outputFrames) {
    try { stretch->processor.process(input, frames, output, outputFrames); return true; }
    catch (...) { return false; }
}

bool ETStretchFlush(ETStretch *stretch, ETChannels output, int frames, float speed) {
    try { stretch->processor.flush(output, frames, speed); return true; }
    catch (...) { return false; }
}
