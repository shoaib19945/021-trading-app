class Stock {
  const Stock(this.symbol, this.name, this.basePaise);

  final String symbol;
  final String name;

  /// Previous close in paise; the feed starts from here.
  final int basePaise;
}

const List<Stock> kStocks = [
  Stock('RELIANCE', 'Reliance Industries', 294550),
  Stock('TCS', 'Tata Consultancy Services', 412075),
  Stock('INFY', 'Infosys', 187640),
  Stock('HDFCBANK', 'HDFC Bank', 171230),
  Stock('ICICIBANK', 'ICICI Bank', 128465),
  Stock('SBIN', 'State Bank of India', 83210),
  Stock('ITC', 'ITC', 46825),
  Stock('LT', 'Larsen & Toubro', 365490),
  Stock('BHARTIARTL', 'Bharti Airtel', 159845),
  Stock('AXISBANK', 'Axis Bank', 117680),
];

final Map<String, Stock> kStockBySymbol = {for (final s in kStocks) s.symbol: s};

bool isKnownSymbol(String symbol) => kStockBySymbol.containsKey(symbol);
