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
