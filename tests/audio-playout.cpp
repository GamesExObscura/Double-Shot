// SPDX-License-Identifier: GPL-2.0-only
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <mmsystem.h>
#include <algorithm>
#include <cmath>
#include <deque>
#include <iostream>
#include <stdexcept>
#include <source_location>
#include <vector>

namespace FakeAudio {
struct Device {
    std::deque<WAVEHDR*> queue;
    std::vector<unsigned char> submitted;
    bool paused{};
    double now{},end{};
    unsigned starvation{},pause_calls{},restart_calls{};
} state;
void Advance(double now) {
    if(!state.paused) {
        while(!state.queue.empty()&&state.end<=now) {
            auto* h=state.queue.front();state.queue.pop_front();
            h->dwFlags=(h->dwFlags&~WHDR_INQUEUE)|WHDR_DONE;
            if(state.queue.empty()) {if(now-state.end>50)++state.starvation;}
            else state.end+=state.queue.front()->dwBufferLength*1000000.0/192000;
        }
    }
    state.now=now;
}
}
MMRESULT WINAPI FakeOpen(LPHWAVEOUT out,UINT,LPCWAVEFORMATEX format,DWORD_PTR,DWORD_PTR,DWORD) {
    if(format->nSamplesPerSec!=48000||format->nChannels!=2||format->wBitsPerSample!=16)return WAVERR_BADFORMAT;
    FakeAudio::state={};*out=reinterpret_cast<HWAVEOUT>(&FakeAudio::state);return 0;
}
MMRESULT WINAPI FakePause(HWAVEOUT){FakeAudio::state.paused=true;++FakeAudio::state.pause_calls;return 0;}
MMRESULT WINAPI FakeRestart(HWAVEOUT){
    auto& s=FakeAudio::state;s.paused=false;++s.restart_calls;
    if(!s.queue.empty())s.end=s.now+s.queue.front()->dwBufferLength*1000000.0/192000;
    return 0;
}
MMRESULT WINAPI FakePrepare(HWAVEOUT,LPWAVEHDR h,UINT){h->dwFlags=WHDR_PREPARED;return 0;}
MMRESULT WINAPI FakeUnprepare(HWAVEOUT,LPWAVEHDR h,UINT){
    if(h->dwFlags&WHDR_INQUEUE)return WAVERR_STILLPLAYING;h->dwFlags=0;return 0;
}
MMRESULT WINAPI FakeWrite(HWAVEOUT,LPWAVEHDR h,UINT){
    auto& s=FakeAudio::state;
    if(!(h->dwFlags&WHDR_PREPARED))return WAVERR_UNPREPARED;
    if(s.queue.empty()&&!s.paused)s.end=s.now+h->dwBufferLength*1000000.0/192000;
    h->dwFlags=(h->dwFlags&~WHDR_DONE)|WHDR_INQUEUE;s.queue.push_back(h);
    const auto* first=reinterpret_cast<const unsigned char*>(h->lpData);
    s.submitted.insert(s.submitted.end(),first,first+h->dwBufferLength);return 0;
}
MMRESULT WINAPI FakeReset(HWAVEOUT){
    for(auto* h:FakeAudio::state.queue)h->dwFlags=(h->dwFlags&~WHDR_INQUEUE)|WHDR_DONE;
    FakeAudio::state.queue.clear();return 0;
}
MMRESULT WINAPI FakeClose(HWAVEOUT){return 0;}
#define waveOutOpen FakeOpen
#define waveOutPause FakePause
#define waveOutRestart FakeRestart
#define waveOutPrepareHeader FakePrepare
#define waveOutUnprepareHeader FakeUnprepare
#define waveOutWrite FakeWrite
#define waveOutReset FakeReset
#define waveOutClose FakeClose
#define wmain ReceiverInteractiveMain
#include "AllyReceiver.cpp"
#undef wmain

void Require(bool ok,const std::source_location& at=std::source_location::current()){
    if(!ok)throw std::runtime_error("audio playout regression at line "+std::to_string(at.line()));
}
int wmain(){
    try {
        unsigned legacy_starvation=0;
        for(bool buffered:{false,true}) {
            Audio audio(buffered);std::vector<unsigned char> expected;
            constexpr double period=416*1000000.0/48000;
            constexpr int jitter[]{0,8000,-5000,6000,-1000,4000,-4000};
            for(unsigned i=0;i<1000;++i) {
                FakeAudio::Advance(std::max(FakeAudio::state.now,i*period+jitter[i%7]));
                std::array<unsigned char,a::PcmBytes> pcm{};
                for(unsigned j=0;j<pcm.size();++j)pcm[j]=(i+j)&255;
                expected.insert(expected.end(),pcm.begin(),pcm.end());audio.Write(pcm);
            }
            std::cout<<"mode="<<buffered<<" dropped="<<audio.dropped<<" starvation="<<FakeAudio::state.starvation
                     <<" underruns="<<audio.underruns<<" prerolls="<<audio.prerolls<<" peak="<<audio.max_queued<<'\n';
            Require(audio.dropped==0&&FakeAudio::state.submitted==expected);
            if(!buffered){legacy_starvation=FakeAudio::state.starvation;Require(legacy_starvation>0&&FakeAudio::state.pause_calls==0);}
            else {
                Require(FakeAudio::state.starvation==0&&audio.underruns==0&&audio.prerolls==1&&audio.max_queued<=12);
                FakeAudio::Advance(FakeAudio::state.now+200000);
                const std::array<unsigned char,a::PcmBytes> pcm{};
                audio.Write(pcm);Require(!audio.playing&&audio.underruns==1);
                audio.Write(pcm);Require(!audio.playing);
                audio.Write(pcm);Require(audio.playing&&audio.prerolls==2);
            }
        }
        for(bool buffered:{false,true}) {
            Audio audio(buffered);const std::array<unsigned char,a::PcmBytes> pcm{};
            for(unsigned i=0;i<13;++i)audio.Write(pcm);
            Require(audio.written==(buffered?12u:6u)&&audio.dropped==(buffered?1u:7u));
        }
        {Audio audio(true);const std::array<unsigned char,a::PcmBytes> pcm{};
         audio.Write(pcm);Require(!audio.playing&&audio.prerolls==0);}
        std::cout<<"PASS: same 1000-packet jitter trace: legacy starvations="<<legacy_starvation
                 <<", buffered=0; PCM byte identity, 3-packet startup/re-prime, bounded 12-slot queue, legacy 6-slot Cemu path and disconnect reset\n";
        return 0;
    }catch(const std::exception& e){std::cerr<<e.what()<<'\n';return 1;}
}
