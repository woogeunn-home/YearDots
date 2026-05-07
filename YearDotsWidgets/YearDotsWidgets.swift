//
//  YearDotsWidgets.swift
//  YearDotsWidgets
//
//  Created by 김우근 on 3/28/26.
//

import WidgetKit
import SwiftUI

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), configuration: ConfigurationAppIntent())
    }

    func snapshot(for configuration: ConfigurationAppIntent, in context: Context) async -> SimpleEntry {
        SimpleEntry(date: Date(), configuration: configuration)
    }
    
    func timeline(for configuration: ConfigurationAppIntent, in context: Context) async -> Timeline<SimpleEntry> {
        let currentDate = Date()
        let entry = SimpleEntry(date: currentDate, configuration: configuration)
        let nextMidnight = Calendar.current.nextDate(
            after: currentDate,
            matching: DateComponents(hour: 0, minute: 0, second: 0),
            matchingPolicy: .nextTime
        ) ?? Calendar.current.date(byAdding: .day, value: 1, to: currentDate)!

        return Timeline(entries: [entry], policy: .after(nextMidnight))
    }

//    func relevances() async -> WidgetRelevances<ConfigurationAppIntent> {
//        // Generate a list containing the contexts this widget is relevant in.
//    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let configuration: ConfigurationAppIntent
}

struct YearDotsWidgetsEntryView : View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    var entry: Provider.Entry

    private var primaryColor: Color {
        colorScheme == .dark ? .white : .black
    }

    var body: some View {
        let progress = YearProgress(date: entry.date)

        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(progress.yearText)
                    .font(.system(size: 10, weight: .semibold, design: .default))
                    .kerning(0.6)
                    .foregroundStyle(primaryColor.opacity(0.68))

                Text(progress.percentageText)
                    .font(.system(size: 10, weight: .semibold, design: .default))
                    .foregroundStyle(primaryColor.opacity(0.30))
            }

            DotGridView(progress: progress, family: family)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .padding(.horizontal, 5)
        .padding(.top, 5)
        .padding(.bottom, 9)
    }
}

struct YearDotsWidgets: Widget {
    let kind: String = "YearDotsWidgets"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: ConfigurationAppIntent.self, provider: Provider()) { entry in
            YearDotsWidgetsEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    WidgetBackground()
                }
        }
        .configurationDisplayName("Year Dots")
        .description("365개의 점으로 올해의 진행 상황을 보여줍니다.")
        .supportedFamilies([.systemMedium])
    }
}

private struct YearProgress {
    let yearText: String
    let percentageText: String
    let months: [MonthProgress]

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

            return MonthProgress(totalDays: totalDays, passedDays: passedDays, todayIndex: todayIndex)
        }
    }
}

private struct DotGridView: View {
    let progress: YearProgress
    let family: WidgetFamily
    @Environment(\.colorScheme) private var colorScheme
    private let maxDaysInMonth = 31

    private var spacing: CGFloat {
        switch family {
        case .systemMedium:
            return 2.5
        case .systemLarge:
            return 3
        default:
            return 2.5
        }
    }

    private var verticalSpacing: CGFloat {
        7.5
    }

    private var dotSize: CGFloat {
        switch family {
        case .systemMedium:
            return 2
        case .systemLarge:
            return 3
        default:
            return 1.5
        }
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(minimum: 0, maximum: .infinity), spacing: spacing), count: maxDaysInMonth)
    }

    var body: some View {
        VStack(spacing: verticalSpacing) {
            ForEach(Array(progress.months.enumerated()), id: \.offset) { item in
                let month = item.element

                LazyVGrid(columns: columns, alignment: .leading, spacing: spacing) {
                    ForEach(0..<maxDaysInMonth, id: \.self) { dayIndex in
                        if dayIndex < month.totalDays {
                            Rectangle()
                                .fill(color(for: dayIndex, in: month))
                                .frame(width: dotSize, height: dotSize)
                        } else {
                            Color.clear
                                .frame(width: dotSize, height: dotSize)
                        }
                    }
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private func color(for dayIndex: Int, in month: MonthProgress) -> Color {
        if dayIndex == month.todayIndex {
            return Color(red: 1, green: 79 / 255, blue: 79 / 255)
        }

        let primary: Color = colorScheme == .dark ? .white : .black
        return dayIndex < month.passedDays ? primary.opacity(0.18) : primary
    }
}

private struct WidgetBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    var body: some View {
        colorScheme == .dark ? Color.black : Color.white
    }
}

private struct MonthProgress {
    let totalDays: Int
    let passedDays: Int
    let todayIndex: Int?
}
