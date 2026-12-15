import Foundation

func close(_ a: Double, _ b: Double) { precondition(abs(a - b) < 0.000001) }
for rig in PulleyModel.Rig.allCases {
    var model = PulleyModel(rig: rig)
    model.pull(0.5)
    close(model.height, 0.5 / rig.advantage)
    close(model.work, model.potentialEnergy)
    model.pull(100)
    close(model.height, 1)
    close(model.rope, rig.advantage)
    close(model.work, 98.1)
    model.pull(-100)
    close(model.height, 0)
    close(model.rope, 0)
}
close(PulleyModel(rig: .fixed).force, 98.1)
close(PulleyModel(rig: .moving).force, 49.05)
print("Physics checks passed")

precondition(Shot.cuts.count == Shot.allCases.count + 1)
close(Shot.duration, 180)
for (shot, next) in zip(Shot.allCases, Shot.cuts.dropFirst()) {
    precondition(Shot.at(shot.start) == shot)
    precondition(Shot.at(next - 0.001) == shot)
}
for (start, end) in [(36.0, 57.0), (82.0, 105.0), (132.0, 155.0)] {
    close(Double(ProjectionFrame(second: start).lift), 0)
    close(Double(ProjectionFrame(second: (start + end) / 2).lift), 0.5)
    close(Double(ProjectionFrame(second: end).lift), 1)
}
print("180-second storyboard and lift cues passed")
