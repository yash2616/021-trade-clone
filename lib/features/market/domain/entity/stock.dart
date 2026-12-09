enum Stock {
  reliance('RELIANCE', 'Reliance Industries', 142530),
  tcs('TCS', 'Tata Consultancy Services', 327615),
  infy('INFY', 'Infosys', 155080),
  hdfc('HDFCBANK', 'HDFC Bank', 94520),
  icici('ICICIBANK', 'ICICI Bank', 137845),
  sbin('SBIN', 'State Bank of India', 82490),
  itc('ITC', 'ITC Limited', 41965),
  lt('LT', 'Larsen & Toubro', 354060),
  airtel('BHARTIARTL', 'Bharti Airtel', 193410),
  axis('AXISBANK', 'Axis Bank', 115535);

  const Stock(this.symbol, this.company, this.close);
  final String symbol, company;
  final int close;

  static Stock parse(String s) => values.firstWhere((v) => v.symbol == s);
}
