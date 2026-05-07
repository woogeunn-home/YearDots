//
//  ContentView.swift
//  YearDots
//
//  Created by 김우근 on 3/28/26.
//

import SwiftUI

struct ContentView: View {
    @Environment(\.colorScheme) private var colorScheme
    private let progress = AppYearProgress(date: .now)
    private let contentHorizontalPadding: CGFloat = 24
    private let contentTopPadding: CGFloat = 24
    private let contentBottomPadding: CGFloat = 28
    private let headerSpacing: CGFloat = 24
    private let headerTextSpacing: CGFloat = 8
    private let headerLeadingOffset: CGFloat = -2

    private var primaryColor: Color {
        colorScheme == .dark ? .white : .black
    }

    var body: some View {
        YearDotsSurface {
            VStack(alignment: .leading, spacing: headerSpacing) {
                HStack(alignment: .firstTextBaseline, spacing: headerTextSpacing) {
                    Text(progress.yearText)
                        .font(.system(size: 24, weight: .medium, design: .default))
                        .kerning(0.6)
                        .foregroundStyle(primaryColor)

                    Text(progress.percentageText)
                        .font(.system(size: 24, weight: .medium, design: .default))
                        .foregroundStyle(primaryColor.opacity(0.42))
                }
                .offset(x: headerLeadingOffset)

                AppDotGridView(progress: progress)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .padding(.horizontal, contentHorizontalPadding)
            .padding(.top, contentTopPadding)
            .padding(.bottom, contentBottomPadding)
        }
    }
}

private struct AppYearProgress {
    let yearText: String
    let percentageText: String
    let months: [AppMonthProgress]

    init(date: Date) {
        let calendar = Calendar(identifier: .gregorian)
        let year = calendar.component(.year, from: date)
        let currentMonth = calendar.component(.month, from: date)
        let currentDay = calendar.component(.day, from: date)
        let daysInYear = calendar.range(of: .day, in: .year, for: date)?.count ?? 365
        let dayOfYear = calendar.ordinality(of: .day, in: .year, for: date) ?? 1
        yearText = String(year)
        percentageText = "\(Int((Double(daysInYear - dayOfYear) / Double(daysInYear) * 100).rounded()))%"

        months = (1...12).compactMap { month in
            let components = DateComponents(year: year, month: month, day: 1)
            guard
                let monthDate = calendar.date(from: components),
                let dayRange = calendar.range(of: .day, in: .month, for: monthDate)
            else {
                return nil
            }

            let totalDays = dayRange.count
            let passedDays: Int
            let todayIndex: Int?

            if month < currentMonth {
                passedDays = totalDays
                todayIndex = nil
            } else if month == currentMonth {
                passedDays = min(currentDay, totalDays)
                todayIndex = min(currentDay - 1, totalDays - 1)
            } else {
                passedDays = 0
                todayIndex = nil
            }

            return AppMonthProgress(totalDays: totalDays, passedDays: passedDays, todayIndex: todayIndex)
        }
    }
}

private struct AppDotGridView: View {
    let progress: AppYearProgress
    @Environment(\.colorScheme) private var colorScheme
    private let maxDaysInMonth = 31

    private var pastDayColor: Color {
        colorScheme == .dark ? Color.white.opacity(0.90) : Color.black.opacity(0.90)
    }
    private var futureDayColor: Color {
        colorScheme == .dark ? Color.white.opacity(0.30) : Color.black.opacity(0.18)
    }

    var body: some View {
        GeometryReader { geometry in
            let metrics = layoutMetrics(for: geometry.size.width)

            VStack(spacing: metrics.spacing) {
                ForEach(Array(progress.months.enumerated()), id: \.offset) { item in
                    let month = item.element

                    HStack(spacing: metrics.spacing) {
                        ForEach(0..<maxDaysInMonth, id: \.self) { dayIndex in
                            if dayIndex < month.totalDays {
                                if dayIndex == month.todayIndex {
                                    AppBlinkingSquare(
                                        size: metrics.squareSize,
                                        cornerRadius: metrics.cornerRadius
                                    )
                                } else {
                                    RoundedRectangle(cornerRadius: metrics.cornerRadius, style: .continuous)
                                        .fill(baseColor(for: dayIndex, in: month))
                                        .frame(width: metrics.squareSize, height: metrics.squareSize)
                                }
                            } else {
                                Color.clear
                                    .frame(width: metrics.squareSize, height: metrics.squareSize)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
    }

    private func baseColor(for dayIndex: Int, in month: AppMonthProgress) -> Color {
        dayIndex < month.passedDays ? futureDayColor : pastDayColor
    }

    private func layoutMetrics(for width: CGFloat) -> (squareSize: CGFloat, spacing: CGFloat, cornerRadius: CGFloat) {
        let clampedWidth = max(width, 320)
        let squareSize = min(max(clampedWidth * 0.0055, 2), 6)
        let totalSquareWidth = CGFloat(maxDaysInMonth) * squareSize
        let remainingWidth = max(clampedWidth - totalSquareWidth, 0)
        let spacing = remainingWidth / CGFloat(maxDaysInMonth - 1)
        let cornerRadius = max(squareSize * 0.2, 1)
        return (squareSize, spacing, cornerRadius)
    }
}

private struct AppMonthProgress {
    let totalDays: Int
    let passedDays: Int
    let todayIndex: Int?
}

private struct AppBlinkingSquare: View {
    let size: CGFloat
    let cornerRadius: CGFloat
    private let blinkDuration: TimeInterval = 1.2
    private let brightOpacity = 1.0
    private let dimOpacity = 0.35

    var body: some View {
        TimelineView(.animation) { context in
            let opacity = blinkingOpacity(at: context.date)

            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(Color(red: 1, green: 79 / 255, blue: 79 / 255))
                .opacity(opacity)
                .frame(width: size, height: size)
        }
        .frame(width: size, height: size)
    }

    private func blinkingOpacity(at date: Date) -> Double {
        let phase = date.timeIntervalSinceReferenceDate.remainder(dividingBy: blinkDuration) / blinkDuration
        let easedPhase = 0.5 - 0.5 * cos(phase * .pi * 2)
        return dimOpacity + (brightOpacity - dimOpacity) * easedPhase
    }
}

private struct YearDotsSurface<Content: View>: NSViewRepresentable {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    func makeNSView(context: Context) -> NSHostingView<Content> {
        let hostingView = NSHostingView(rootView: content)
        hostingView.wantsLayer = true
        let bgColor: NSColor = context.environment.colorScheme == .dark ? .black : .white
        hostingView.layer?.backgroundColor = bgColor.cgColor

        DispatchQueue.main.async {
            hostingView.window?.titlebarAppearsTransparent = true
            hostingView.window?.titleVisibility = .visible
            hostingView.window?.backgroundColor = bgColor
            hostingView.window?.isOpaque = true
        }

        return hostingView
    }

    func updateNSView(_ nsView: NSHostingView<Content>, context: Context) {
        nsView.rootView = content
        let bgColor: NSColor = context.environment.colorScheme == .dark ? .black : .white
        nsView.layer?.backgroundColor = bgColor.cgColor

        DispatchQueue.main.async {
            nsView.window?.titlebarAppearsTransparent = true
            nsView.window?.titleVisibility = .visible
            nsView.window?.backgroundColor = bgColor
            nsView.window?.isOpaque = true
        }
    }
}
