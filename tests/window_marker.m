// Only linked into the disposable loopback visibility test.
#import <AppKit/AppKit.h>
#import <ScreenCaptureKit/ScreenCaptureKit.h>
#import <mach/mach_time.h>
#import <unistd.h>

// Two guard colors bound a vertical stripe carrying eight bits followed
// by their complement. The optional toolbar word runs horizontally.

static int decode(const uint8_t *p, size_t row, int h) {
    int top = -1, bottom = -1;
    for (int y=0; y<h; ++y) {
        const uint8_t *at = p + row*y;
        if (at[0]>190 && at[1]<125 && at[2]>190 && top<0) top=y;
        if (at[0]>200 && at[1]>200 && at[2]<175) bottom=y;
    }
    if (top<0 || bottom-top<(row==4 ? 45 : 100)) return 0;
    unsigned bits=0;
    for (int i=0; i<16; i++) {
        int y=top+((bottom-top+1)*(5+2*i))/40;
        const uint8_t *at = p + row*y;
        if (at[0]>190 && at[1]<125 && at[2]<125) bits|=(1u<<i);
        else if (!(at[0]<125 && at[1]>190 && at[2]>190)) return 0;
    }
    if (((bits>>8) ^ (bits&255)) != 255 || (bits&127)>100 || !(bits&127)) return 0;
    return bits&255;
}

@interface MarkerObserver: NSObject <SCStreamOutput, SCStreamDelegate>
@end
@implementation MarkerObserver
- (void)stream:(SCStream *)stream didStopWithError:(NSError *)error {
    fprintf(stderr,"STOPPED %ld\n",(long)error.code);
}
- (void)stream:(SCStream *)stream didOutputSampleBuffer:(CMSampleBufferRef)buffer ofType:(SCStreamOutputType)type {
    if (type!=SCStreamOutputTypeScreen || !CMSampleBufferIsValid(buffer)) return;
    uint64_t now=clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
    NSArray *metadata=(__bridge NSArray*)CMSampleBufferGetSampleAttachmentsArray(buffer,false);
    NSDictionary *frame=metadata.firstObject;
    if (!frame[SCStreamFrameInfoStatus] || [frame[SCStreamFrameInfoStatus] intValue]!=SCFrameStatusComplete) return;
    uint64_t at=[frame[SCStreamFrameInfoDisplayTime] unsignedLongLongValue];
    if (!at) return;
    mach_timebase_info_data_t scale;
    mach_timebase_info(&scale);
    uint64_t displayed=(uint64_t)((__uint128_t)at*scale.numer/scale.denom);
    CVPixelBufferRef img=CMSampleBufferGetImageBuffer(buffer);
    if (!img || CVPixelBufferGetPixelFormatType(img)!=kCVPixelFormatType_32BGRA
            || CVPixelBufferLockBaseAddress(img,kCVPixelBufferLock_ReadOnly)!=kCVReturnSuccess) return;
    size_t w=CVPixelBufferGetWidth(img), h=CVPixelBufferGetHeight(img);
    const uint8_t *column=(const uint8_t*)CVPixelBufferGetBaseAddress(img)+4*(w*84/100);
    size_t stride=CVPixelBufferGetBytesPerRow(img);
    int word=decode(column,stride,(int)h);
    // For an undecodable sample record only uniform light or dark.
    if (word==0) {
        int light=0, dark=0;
        for (int i=0;i<9;i++) {
            const uint8_t *at=column+(h*(35+i*4)/100)*stride;
            if (at[0]>204 && at[1]>204 && at[2]>204) light++;
            if (at[0]<64 && at[1]<64 && at[2]<64) dark++;
        }
        if (light==9) word=-1;
        if (dark==9) word=-2;
    }
#ifdef ARTERY_TOOLBAR
    int address=0;
    const uint8_t *start=CVPixelBufferGetBaseAddress(img);
    for (int y=0; y<(int)h/4 && !address; y+=3)
        address=decode(start+y*stride,4,(int)w);
#endif
    CVPixelBufferUnlockBaseAddress(img,kCVPixelBufferLock_ReadOnly);
#ifdef ARTERY_TOOLBAR
    fprintf(stderr,"PIXEL %llu %llu %d %d\n",displayed,now,word,address);
#else
    fprintf(stderr,"PIXEL %llu %llu %d\n",displayed,now,word);
#endif
}
@end

static MarkerObserver *observer;
static SCStream *stream;
void artery_watch_marker(uint64_t windowID) {
    if (!windowID || stream || ![NSProcessInfo.processInfo.arguments containsObject:@"--verify"]) return;
    // Never fall back to enumerating desktops or other applications.
    [SCShareableContent getCurrentProcessShareableContentWithCompletionHandler:^(SCShareableContent *set, NSError *error) {
        for (SCWindow *w in set.windows) {
            if (w.windowID != windowID || w.owningApplication.processID!=getpid()) continue;
            SCContentFilter *filter=[[SCContentFilter alloc] initWithDesktopIndependentWindow:w];
            SCStreamConfiguration *cfg=[SCStreamConfiguration new];
            cfg.showsCursor=NO;
            cfg.ignoreShadowsSingleWindow=YES;
            cfg.includeChildWindows=NO;
            cfg.capturesAudio=NO;
            cfg.captureMicrophone=NO;
            cfg.width=800;
            cfg.height=600;
            cfg.minimumFrameInterval=CMTimeMake(1,120);
            cfg.pixelFormat=kCVPixelFormatType_32BGRA;
            observer=[MarkerObserver new];
            stream=[[SCStream alloc] initWithFilter:filter configuration:cfg delegate:observer];
            NSError *issue=nil;
            if (![stream addStreamOutput:observer type:SCStreamOutputTypeScreen sampleHandlerQueue:dispatch_queue_create("test.window.marker",DISPATCH_QUEUE_SERIAL) error:&issue]) {
                fprintf(stderr,"NOOUTPUT %ld\n",(long)issue.code);
                return;
            }
            [stream startCaptureWithCompletionHandler:^(NSError *issue) {
                fprintf(stderr, "MONITOR %ld\n",(long)issue.code);
            }];
            return;
        }
        fprintf(stderr,"NOMATCH %ld\n",(long)error.code);
    }];
}
