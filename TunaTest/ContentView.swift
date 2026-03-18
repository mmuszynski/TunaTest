//
//  ContentView.swift
//  TunaTest
//
//  Created by Mike Muszynski on 3/9/26.
//

import SwiftUI
import Tuna
import Music
import MusicStaffView
import Combine

struct ContentView: View {
    @AppStorage("strategySelection") var strategy: EstimationStrategy = .yin
    @AppStorage("sensitivity") var sensitivity: Double = -100
    
    @State var controller = PitchDetectorController()
    var placeholderPitch = MusicPitch.b.octave(4)
    
    var pitch: MusicPitch {
        controller.pitch ?? placeholderPitch
    }
    
    var clef: MusicClef {
        [MusicClef.bass, .treble].min(by: { clef1, clef2 in
            abs(pitch.quarter.offset(in: clef1)) < abs(pitch.quarter.offset(in: clef2))
        }) ?? .treble
    }
    
    var body: some View {
        VStack {
            MusicStaffView {
                clef
                MusicNote(pitch: pitch, rhythm: .quarter)
                    .foregroundStyle(controller.pitch == nil ? .secondary : .primary)
            }
            
            Text(controller.pitch?.description ?? "--")
            Text(String(describing: controller.engine.signalLevel))
            HStack {
                Slider(value: $sensitivity, in: -100...0)
                Text("\(sensitivity, format: .number.precision(.significantDigits(2)))")
            }
            
            Picker("Method", selection: $strategy) {
                ForEach(EstimationStrategy.allCases, id: \.self) { strat in
                    Text(strat.rawValue)
                }
            }
                
        }
        .padding()
        .onAppear {
            Task {
                do {
                    try await controller.setupAudioSession()
                    controller.sensitivity = Float(sensitivity)
                    controller.start()
                } catch {
                    fatalError()
                }
            }
        }
        .onDisappear {
            controller.stop()
        }
        .onChange(of: sensitivity) { oldValue, newValue in
            self.controller.sensitivity = Float(newValue)
        }
        .onChange(of: strategy) { oldValue, newValue in
            self.controller.stop()
            self.controller.engine = PitchEngine(estimationStrategy: newValue)
            self.controller.start()
        }
    }
}

#Preview {
    ContentView()
}
