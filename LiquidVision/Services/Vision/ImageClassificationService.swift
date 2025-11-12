//
//  ImageClassificationService.swift
//  LiquidVision
//
//  Created by Yassine Lamtalaa on 10/21/25.
//
import Foundation
import CoreImage
import UIKit

protocol ImageClassificationServicing {
    func classify(image: UIImage) async throws -> ClassificationResult
}
