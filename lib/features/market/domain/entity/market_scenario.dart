/// How the simulated market moves. Used by the debug console.
enum MarketScenario {
  normal('Normal'),
  bull('Bull'),
  bear('Bear'),
  volatile('High volatility'),

  /// RELIANCE and TCS swap the biggest gain and loss every three seconds,
  /// to show holdings reordering by P&L.
  crossover('P&L crossover');

  const MarketScenario(this.label);
  final String label;
}
