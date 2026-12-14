//
//  PinnedTabBarItemsView.swift
//  azooKey
//
//  フォークで追加：候補の列が空いているときに、タブバーでピン留めしたアイテムを
//  小豆ボタンの横に並べ、タブバーを開かずに1タップで実行できるようにする。
//

import CustardKit
import SwiftUI

@MainActor
struct PinnedTabBarItemsView<Extension: ApplicationSpecificKeyboardViewExtension>: View {
    @Environment(\.userActionManager) private var action
    @EnvironmentObject private var variableStates: VariableStates
    /// タブバーの設定はファイルから読むため、bodyのたびに読まないよう表示時に一度だけ読み込む
    @State private var items: [TabBarItem] = []

    private var buttonHeight: CGFloat {
        Design.keyboardBarHeight(
            interfaceHeight: variableStates.interfaceSize.height,
            context: variableStates.layoutContext
        ) * 0.6
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                ForEach(items.indices, id: \.self) { i in
                    itemView(items[i])
                        .accessibilityIdentifier("keyboard-pinned-tabbar-item-\(i)")
                }
            }
        }
        .onAppear {
            self.items = Self.loadPinnedItems(variableStates: variableStates)
        }
    }

    private func itemView(_ item: TabBarItem) -> some View {
        Button {
            KeyboardFeedback<Extension>.click()
            self.action.registerActions(Self.inlineActions(item.actions), variableStates: variableStates)
        } label: {
            switch item.label {
            case let .text(text):
                Text(text)
            case let .image(image):
                Image(systemName: image)
            }
        }
        .buttonStyle(ResultButtonStyle<Extension>(height: buttonHeight))
    }

    /// タブバーの中では「タブバーを切り替える」でタブバーを閉じるが、ここではタブバーは開いていないため、
    /// そのまま実行するとタブバーが開いてしまう。閉じる操作に置き換える。
    private static func inlineActions(_ actions: [CodableActionData]) -> [ActionType] {
        actions.map {
            switch $0.actionType {
            case .setTabBar(.toggle): .setTabBar(.off)
            case let other: other
            }
        }
    }

    private static func loadPinnedItems(variableStates: VariableStates) -> [TabBarItem] {
        let tabBarData = if let data = try? variableStates.tabManager.config.custardManager.tabbar(identifier: 0),
                            data.items.count > 0 {
            data
        } else {
            TabBarData.default
        }
        return tabBarData.items.filter { $0.pinned }
    }
}
