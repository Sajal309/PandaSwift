import XCTest
@testable import PandaSwift

final class Phase9VizExportTests: XCTestCase {

    func makeDF() -> DataFrame {
        DataFrame([
            "name": AnySeries(Series(["Alice", "Bob", "Charlie"])),
            "age": AnySeries(Series([25, 30, 35])),
            "score": AnySeries(Series([95.5, 87.0, 91.2])),
        ])
    }

    func makeNumDF() -> DataFrame {
        DataFrame([
            "x": AnySeries(Series([1.0, 2.0, 3.0, 4.0, 5.0])),
            "y": AnySeries(Series([10.0, 20.0, 15.0, 25.0, 30.0])),
        ])
    }

    // MARK: - 9.1 Plotting

    func testSeriesLinePlot() {
        let s = Series<Double>([1, 2, 3, 4, 5])
        let out = s.plot.line()
        XCTAssertTrue(out.contains("*"))
        XCTAssertFalse(out.isEmpty)
    }

    func testSeriesBarPlot() {
        let s = Series<Double>([10, 20, 30, 15, 25])
        let out = s.plot.bar()
        XCTAssertTrue(out.contains("█"))
        XCTAssertFalse(out.isEmpty)
    }

    func testSeriesBarHorizontal() {
        let s = Series<Double>([10, 20, 30])
        let out = s.plot.bar(horizontal: true)
        XCTAssertTrue(out.contains("█"))
        XCTAssertFalse(out.isEmpty)
    }

    func testSeriesHist() {
        let s = Series<Double>([1, 2, 2, 3, 3, 3, 4, 4, 5])
        let out = s.plot.hist(bins: 5)
        XCTAssertTrue(out.contains("█"))
        XCTAssertFalse(out.isEmpty)
    }

    func testDataFrameLinePlot() {
        let df = makeNumDF()
        let out = df.plot.line()
        XCTAssertTrue(out.contains("*"))
    }

    func testDataFrameBarPlot() {
        let df = makeNumDF()
        let out = df.plot.bar()
        XCTAssertTrue(out.contains("█"))
    }

    func testDataFrameScatterPlot() {
        let df = makeNumDF()
        let out = df.plot.scatter(x: "x", y: "y")
        XCTAssertTrue(out.contains("●"))
    }

    func testDataFrameHist() {
        let df = makeNumDF()
        let out = df.plot.hist(title: "Score Distribution")
        XCTAssertTrue(out.contains("Score Distribution"))
    }

    // MARK: - 9.2 ASCII Chart backend

    func testASCIIChartLine() {
        let chart = ASCIIChart(width: 60, height: 15)
        let out = chart.line(x: [1, 2, 3, 4, 5], y: [10, 20, 15, 25, 30])
        XCTAssertTrue(out.contains("*"))
        XCTAssertTrue(out.contains("|"))
    }

    func testASCIIChartBar() {
        let chart = ASCIIChart(width: 60, height: 15)
        let out = chart.bar(labels: ["A", "B", "C"], values: [10, 20, 30])
        XCTAssertTrue(out.contains("█"))
        XCTAssertTrue(out.contains("A"))
    }

    func testASCIIChartBarHorizontal() {
        let chart = ASCIIChart(width: 60, height: 15)
        let out = chart.bar(labels: ["A", "B"], values: [15, 25], horizontal: true)
        XCTAssertTrue(out.contains("█"))
    }

    func testASCIIChartHist() {
        let chart = ASCIIChart(width: 60, height: 20)
        let out = chart.hist(values: [1, 2, 2, 3, 3, 3, 4, 5, 5], bins: 5)
        XCTAssertTrue(out.contains("█"))
    }

    func testASCIIChartScatter() {
        let chart = ASCIIChart(width: 60, height: 15)
        let out = chart.scatter(x: [1, 2, 3, 4], y: [1, 4, 9, 16])
        XCTAssertTrue(out.contains("●"))
    }

    func testASCIIChartLineWithTitle() {
        let chart = ASCIIChart(width: 60, height: 15)
        let out = chart.line(x: [1, 2, 3], y: [1, 2, 3], title: "My Chart", xlabel: "X", ylabel: "Y")
        XCTAssertTrue(out.contains("My Chart"))
    }

    func testASCIIChartEmptyData() {
        let chart = ASCIIChart()
        XCTAssertEqual(chart.line(x: [], y: []), "No data")
        XCTAssertEqual(chart.bar(labels: [], values: []), "No data")
    }

    // MARK: - 9.3 Styling

    func testStyleBackgroundGradient() {
        let df = makeNumDF()
        let html = df.style.backgroundGradient()
        XCTAssertTrue(html.contains("<table"))
        XCTAssertTrue(html.contains("background-color"))
    }

    func testStyleHighlightMax() {
        let df = makeNumDF()
        let html = df.style.highlightMax()
        XCTAssertTrue(html.contains("<table"))
        XCTAssertTrue(html.contains("background-color:yellow"))
    }

    func testStyleHighlightMin() {
        let df = makeNumDF()
        let html = df.style.highlightMin()
        XCTAssertTrue(html.contains("<table"))
        XCTAssertTrue(html.contains("background-color:lightblue"))
    }

    func testStyleFormat() {
        let df = makeNumDF()
        let styled = df.style.format(formatter: ["x": "%.2f", "y": "%.1f"])
        let html = styled.render()
        XCTAssertTrue(html.contains("<table"))
    }

    func testStyleSetPrecision() {
        let df = makeNumDF()
        let styled = df.style.setPrecision(2)
        let markdown = styled.toMarkdown()
        XCTAssertTrue(markdown.contains("2.00"))
    }

    func testStyleToMarkdown() {
        let df = makeDF()
        let md = df.style.toMarkdown()
        XCTAssertTrue(md.contains("Alice"))
        XCTAssertTrue(md.contains("Bob"))
    }

    func testStyleGradientColormap() {
        let df = makeNumDF()
        let html = df.style.backgroundGradient(cmap: "blues")
        XCTAssertTrue(html.contains("table"))
    }

    // MARK: - 9.4 to_latex()

    func testToLatex() {
        let df = makeDF()
        let latex = df.toLatex()
        XCTAssertTrue(latex.contains("\\begin{table}"))
        XCTAssertTrue(latex.contains("\\begin{tabular}"))
        XCTAssertTrue(latex.contains("\\toprule"))
        XCTAssertTrue(latex.contains("\\midrule"))
        XCTAssertTrue(latex.contains("\\bottomrule"))
        XCTAssertTrue(latex.contains("Alice"))
        XCTAssertTrue(latex.contains("Bob"))
    }

    func testToLatexNoIndex() {
        let df = DataFrame([
            "col": AnySeries(Series(["val"])),
        ])
        let latex = df.toLatex(index: false)
        XCTAssertTrue(latex.contains("\\begin{tabular}"))
        XCTAssertFalse(latex.contains("0 &"))
    }

    func testToLatexWithCaption() {
        let df = makeDF()
        let latex = df.toLatex(caption: "My Table", label: "tab:my")
        XCTAssertTrue(latex.contains("\\caption{My Table}"))
        XCTAssertTrue(latex.contains("\\label{tab:my}"))
    }

    func testToLatexEscapeSpecialChars() {
        let df = DataFrame([
            "col_underscore": AnySeries(Series(["a&b", "c%d"])),
        ])
        let latex = df.toLatex()
        XCTAssertTrue(latex.contains("a\\&b"))
        XCTAssertTrue(latex.contains("c\\%d"))
    }
}
