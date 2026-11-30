import CoreLocation
import Testing

@testable import Hereafter

@Suite("CapsuleMapViewModel")
struct CapsuleMapViewModelTests {
    @Test func cannotBuryWithoutALocation() {
        let vm = CapsuleMapViewModel(location: LocationService())
        #expect(!vm.canBury)
        #expect(vm.buryHint != nil)
        vm.buryTapped()
        #expect(!vm.isShowingCreate)
    }

    @Test func buryOpensCreateSheetOnceLocated() {
        let location = LocationService()
        location.overrideCoordinate = CLLocationCoordinate2D(latitude: 39.95, longitude: -75.19)
        let vm = CapsuleMapViewModel(location: location)
        #expect(vm.canBury)
        #expect(vm.buryHint == nil)
        vm.buryTapped()
        #expect(vm.isShowingCreate)
    }
}
