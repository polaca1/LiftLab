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

var pair = LiftRun(shot: .parallel)
close(pair.pull(1), 1)
close(pair.fixed.height, 1)
close(pair.moving.height, 0.5)
precondition(!pair.complete)
close(pair.pull(0.5), 0.5)
close(pair.pull(-0.25), -0.25)
close(pair.fixed.height, 1)
close(pair.moving.height, 0.625)
close(pair.pull(12), 0.75)
precondition(pair.complete)
close(pair.fixed.height, 1)
close(pair.moving.height, 1)
close(pair.pull(0.5), 0)
close(pair.fixed.work, pair.moving.work)

for shot in [Shot.fixed, .moving] {
    var run = LiftRun(shot: shot)
    close(run.pull(-0.25), 0)
    close(run.pull(.nan), 0)
    close(run.pull(run.target), run.target)
    precondition(run.complete)
}
print("Shared rope, rewind, end stops and equal work passed")
