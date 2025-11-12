//
//  VisionTranslationCoordinator.swift
//  LiquidVision
//
//  Created by Coding Assistant on 12/4/25.
//

import Foundation

struct VisionTranslationCoordinator: ViewModelCoordinating {
    func makeViewModel() -> VisionTranslationViewModel {
        VisionTranslationViewModel()
    }
}
