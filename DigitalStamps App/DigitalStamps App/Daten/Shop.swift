//
//  Shop.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 30.04.26.
//

import SwiftUI

struct Shop: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var category: String
    var subHeadline: String
    var imageName: String
    var color: Color
    var currentStamps: Int
    var totalStamps: Int
    var rewardText: String
    var rewardDescription: String
    var isFavorite: Bool
    var isNew: Bool
}
