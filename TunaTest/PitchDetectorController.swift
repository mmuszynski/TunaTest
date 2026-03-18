//
//  PitchDetectorController.swift
//  TunaTest
//
//  Created by Mike Muszynski on 3/9/26.
//

import Foundation
import Observation
import Tuna
import AVFoundation
import Music
import Combine

#if os(macOS)
import AppKit
#else
import UIKit
#endif


struct PitchResult {
    let date = Date()
    let pitch: Tuna.Pitch
    let level: Float
}

@Observable
class PitchDetectorController {
    var frequency: Double?
    var pitch: MusicPitch?
    var engine = PitchEngine(estimationStrategy: .jains)
    var sensitivity: Float = -100 {
        didSet {
            engine.levelThreshold = sensitivity
        }
    }
    
    var buffer = [PitchResult]()
    
    var pollTimer: AnyCancellable?
    
    //Direct from apple (https://developer.apple.com/documentation/avfoundation/requesting-authorization-to-capture-and-save-media)
    var isAuthorized: Bool {
        get async {
            let status = AVCaptureDevice.authorizationStatus(for: .audio)
            
            // Determine if the user previously authorized camera access.
            var isAuthorized = status == .authorized
            
            // If the system hasn't determined the user's authorization status,
            // explicitly prompt them for approval.
            if status == .notDetermined {
                isAuthorized = await AVCaptureDevice.requestAccess(for: .video)
            }
            
            return isAuthorized
        }
    }
    
    func setupEngine() {
        PitchEngine(bufferSize: <#T##AVAudioFrameCount#>, estimationStrategy: <#T##EstimationStrategy#>, audioUrl: <#T##URL?#>, signalTracker: <#T##(any SignalTracker)?#>, delegate: <#T##(any PitchEngineDelegate)?#>, callback: <#T##PitchEngineCallback?##PitchEngineCallback?##(Result<Pitch, any Error>) -> Void#>)
    }
    
    func setupAudioSession() async throws {
        guard await isAuthorized else { return }
    }
    
    func start() {
        engine.delegate = self
        engine.start()
        
        pollTimer = Timer.publish(every: 0.1, on: .main, in: .common)
           .autoconnect()
           .sink { date in
               self.pitch = self.updatedPitch(for: date)
           }
    }
    
    func stop() {
        engine.stop()
    }
    
    func append(_ pitch: Tuna.Pitch, level: Float) {
        buffer.append(PitchResult(pitch: pitch, level: level))
    }
    
    func updatedPitch(for date: Date) -> MusicPitch? {
        //buffer = [PitchResult(pitch: pitch, level: level)]
        
        //filter out anything that's old
        let newBuffer = buffer.filter { date.timeIntervalSince($0.date) < 1.0 }
        buffer = newBuffer
        /*
        if buffer.count < 3 { return }
        
        //pick the pitch that shows up the most
        var counts: [String: Int] = [:]
        for pitch in buffer {
            counts[pitch.pitch.note.description] = ( counts[pitch.pitch.note.description] ?? 0 ) + 1
        }
        
        if let maxNote = counts.max(by: { $0.value < $1.value })?.key {
            let musicPitch = MusicPitch(string: maxNote)
            self.pitch = musicPitch
        }
         */
        
        guard let last = buffer.last else {
            return nil
        }
        
        let musicPitch = MusicPitch(string: last.pitch.note.description)
        return musicPitch
    }
}

extension PitchDetectorController: PitchEngineDelegate {
    func pitchEngine(_ pitchEngine: Tuna.PitchEngine, didReceive result: Result<Tuna.Pitch, any Error>) {
        switch result {
            case .success(let pitch):
            self.append(pitch, level: engine.signalLevel)
            case .failure:
            break
        }
    }
    
    
}
