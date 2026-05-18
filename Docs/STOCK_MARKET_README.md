# Stock Market Simulator for Godot

A comprehensive stock market simulation system for Godot 4 that generates random companies with dynamic stock prices that fluctuate over time.

## Features

- **Random Company Generation**: Creates 5-15 companies with unique names, tickers, and sectors
- **Dynamic Price Updates**: Stock prices update on a configurable interval with realistic volatility
- **Market Trends**: Overall market sentiment affects all stocks
- **Company Trends**: Individual companies have their own trends (bullish/bearish)
- **Price History**: Track price changes over time
- **Market Events**: Automatic detection of market crashes and booms
- **Portfolio System**: Optional player trading system (PortfolioManager)
- **Signals**: React to price changes and market events in real-time

## Files Included

- **StockMarket.gd** - Main stock market simulation singleton
- **StockMarketUI.gd** - Example UI for displaying stocks
- **stock_market_ui.tscn** - Example scene file
- **PortfolioManager.gd** - Optional player portfolio/trading system

## Setup Instructions

### 1. Add StockMarket as Autoload

1. Go to **Project → Project Settings → Autoload**
2. Add `StockMarket.gd` with the name "StockMarket"
3. Click "Add"

### 2. (Optional) Add PortfolioManager as Autoload

If you want player trading functionality:

1. Go to **Project → Project Settings → Autoload**
2. Add `PortfolioManager.gd` with the name "Portfolio"
3. Click "Add"

### 3. Configure Settings (Optional)

You can adjust the market behavior by editing the export variables in `StockMarket.gd`:

```gdscript
@export var update_interval: float = 5.0  # Time between updates
@export var min_companies: int = 5
@export var max_companies: int = 15
@export var min_volatility: float = 0.02  # 2% minimum change
@export var max_volatility: float = 0.15  # 15% maximum change
```

## Basic Usage

### Access the Stock Market

```gdscript
# Get reference to the singleton
var stock_market = get_node("/root/StockMarket")

# Get all companies
var companies = stock_market.get_all_companies()

# Print company info
for company in companies:
	print("%s (%s): $%.2f" % [company.name, company.ticker, company.current_price])
```

### Get Specific Companies

```gdscript
# By ticker
var company = stock_market.get_company_by_ticker("GLTE")

# By name
var company = stock_market.get_company_by_name("Global Tech")

# By sector
var tech_companies = stock_market.get_companies_by_sector("Technology")
```

### Monitor Market Changes

```gdscript
func _ready():
	var stock_market = get_node("/root/StockMarket")
	
	# Connect to signals
	stock_market.market_updated.connect(_on_market_updated)
	stock_market.price_changed.connect(_on_price_changed)
	stock_market.market_crashed.connect(_on_market_crashed)
	stock_market.market_boom.connect(_on_market_boom)

func _on_market_updated():
	print("Market has updated!")

func _on_price_changed(company, old_price: float, new_price: float):
	var change = ((new_price - old_price) / old_price) * 100
	print("%s: $%.2f → $%.2f (%.2f%%)" % [
		company.ticker, 
		old_price, 
		new_price, 
		change
	])

func _on_market_crashed():
	print("MARKET CRASH!")

func _on_market_boom():
	print("MARKET BOOM!")
```

### Get Market Statistics

```gdscript
# Get top performers
var top_5 = stock_market.get_top_performers(5)
for company in top_5:
	print("%s: +%.2f%%" % [company.ticker, company.get_price_change_percent()])

# Get worst performers
var worst_5 = stock_market.get_worst_performers(5)

# Get market summary
var summary = stock_market.get_market_summary()
print("Total Companies: %d" % summary.total_companies)
print("Average Change: %.2f%%" % summary.average_change)
print("Rising: %d | Falling: %d" % [summary.rising_stocks, summary.falling_stocks])
```

### Control the Market

```gdscript
# Change update interval
stock_market.set_update_interval(2.0)  # Update every 2 seconds

# Pause/Resume
stock_market.pause_market()
stock_market.resume_market()
stock_market.toggle_market()

# Reset everything
stock_market.reset_market()

# Add custom company
stock_market.add_custom_company(
	"My Company",
	"MYCMP",
	100.0,  # Initial price
	"Technology",
	0.08  # Volatility
)
```

### Trigger Events

```gdscript
# Force a market crash
stock_market.trigger_market_crash()

# Force a market boom
stock_market.trigger_market_boom()

# Simulate news event for specific company
stock_market.simulate_news_event("GLTE", 0.5)  # Good news (0.5)
stock_market.simulate_news_event("MYCMP", -0.8)  # Bad news (-0.8)
```

## Company Class

Each company has these properties:

```gdscript
company.name              # String: Company name
company.ticker            # String: Stock symbol
company.current_price     # float: Current stock price
company.previous_price    # float: Previous stock price
company.initial_price     # float: Starting price
company.sector            # String: Industry sector
company.volatility        # float: How much price changes
company.trend             # float: Current trend (-1.0 to 1.0)
company.price_history     # Array[float]: Historical prices
```

### Company Methods

```gdscript
# Get price changes
var change = company.get_price_change()  # Dollar amount
var change_percent = company.get_price_change_percent()  # Percentage
var total_change = company.get_total_change_percent()  # Since start

# Check direction
if company.is_rising():
	print("Stock is going up!")
elif company.is_falling():
	print("Stock is going down!")
```

## Portfolio Manager (Trading System)

### Basic Trading

```gdscript
var portfolio = get_node("/root/Portfolio")

# Buy stock
if portfolio.buy_stock("GLTE", 10):
	print("Bought 10 shares!")
else:
	print("Purchase failed")

# Sell stock
if portfolio.sell_stock("GLTE", 5):
	print("Sold 5 shares!")
else:
	print("Sale failed")
```

### Portfolio Information

```gdscript
# Get total portfolio value
var total_value = portfolio.get_portfolio_value()

# Get cash
var cash = portfolio.cash

# Check if you own stock
if portfolio.owns_stock("GLTE"):
	var quantity = portfolio.get_owned_quantity("GLTE")
	print("You own %d shares" % quantity)

# Get profit/loss for a stock
var profit = portfolio.get_stock_profit_loss("GLTE")
if profit > 0:
	print("Profit: $%.2f" % profit)
else:
	print("Loss: $%.2f" % abs(profit))
```

### Portfolio Summary

```gdscript
var summary = portfolio.get_portfolio_summary()

print("Cash: $%.2f" % summary.cash)
print("Holdings Value: $%.2f" % summary.holdings_value)
print("Total Portfolio Value: $%.2f" % summary.total_value)
print("Total Profit/Loss: $%.2f" % summary.total_profit_loss)

# Individual holdings
for holding in summary.holdings:
	print("%s: %d shares @ $%.2f = $%.2f (P/L: $%.2f)" % [
		holding.ticker,
		holding.quantity,
		holding.current_price,
		holding.value,
		holding.profit_loss
	])
```

### Transaction History

```gdscript
# Get all transactions
var transactions = portfolio.get_transaction_history()

# Get last 10 transactions
var recent = portfolio.get_transaction_history(10)

for transaction in recent:
	print("%s: %s %d shares of %s at $%.2f" % [
		Time.get_datetime_string_from_unix_time(transaction.timestamp),
		transaction.type,
		transaction.quantity,
		transaction.ticker,
		transaction.price_per_share
	])
```

### Portfolio Signals

```gdscript
func _ready():
	var portfolio = get_node("/root/Portfolio")
	
	portfolio.cash_changed.connect(_on_cash_changed)
	portfolio.stock_bought.connect(_on_stock_bought)
	portfolio.stock_sold.connect(_on_stock_sold)
	portfolio.transaction_failed.connect(_on_transaction_failed)

func _on_cash_changed(new_amount: float):
	print("Cash: $%.2f" % new_amount)

func _on_stock_bought(ticker: String, quantity: int, price: float):
	print("Bought %d shares of %s at $%.2f" % [quantity, ticker, price])

func _on_stock_sold(ticker: String, quantity: int, price: float):
	print("Sold %d shares of %s at $%.2f" % [quantity, ticker, price])

func _on_transaction_failed(reason: String):
	print("Transaction failed: %s" % reason)
```

## Example: Simple Trading Bot

```gdscript
extends Node

var stock_market
var portfolio

func _ready():
	stock_market = get_node("/root/StockMarket")
	portfolio = get_node("/root/Portfolio")
	
	# Connect to market updates
	stock_market.market_updated.connect(_on_market_updated)

func _on_market_updated():
	# Buy stocks that are falling (buy low)
	var worst = stock_market.get_worst_performers(3)
	for company in worst:
		if company.get_price_change_percent() < -3.0:
			if portfolio.can_afford(company.ticker, 5):
				portfolio.buy_stock(company.ticker, 5)
	
	# Sell stocks that are rising (sell high)
	var best = stock_market.get_top_performers(3)
	for company in best:
		if company.get_price_change_percent() > 5.0:
			if portfolio.owns_stock(company.ticker):
				var quantity = portfolio.get_owned_quantity(company.ticker)
				portfolio.sell_stock(company.ticker, quantity)
```

## Example: Real-time Stock Ticker Display

```gdscript
extends Label

var stock_market

func _ready():
	stock_market = get_node("/root/StockMarket")
	stock_market.market_updated.connect(_update_display)
	_update_display()

func _update_display():
	var companies = stock_market.get_all_companies()
	var ticker_text = ""
	
	for company in companies:
		var color = "green" if company.is_rising() else "red"
		ticker_text += "[color=%s]%s: $%.2f[/color]  " % [
			color,
			company.ticker,
			company.current_price
		]
	
	text = ticker_text
```

## Available Sectors

The stock market generates companies in these sectors:

- Technology
- Finance
- Healthcare
- Energy
- Consumer Goods
- Manufacturing
- Entertainment
- Food & Beverage
- Retail
- Transportation

## Performance Tips

- Use signals rather than checking prices every frame
- Adjust `update_interval` based on your game's needs (higher = less CPU)
- Limit `max_history` in the Company class if memory is a concern
- Consider pausing the market during menus or when not needed

## Customization Ideas

### Add Dividends

```gdscript
# In StockMarket.gd, add to Company class:
var dividend_yield: float = 0.0

# In PortfolioManager.gd:
func collect_dividends():
    for ticker in portfolio.keys():
        var company = stock_market.get_company_by_ticker(ticker)
        if company and company.dividend_yield > 0:
            var dividend = company.current_price * company.dividend_yield * portfolio[ticker]
            cash += dividend
```

### Add Market Hours

```gdscript
# In StockMarket.gd:
var market_hours = {"open": 9, "close": 17}

func is_market_open() -> bool:
    var hour = Time.get_time_dict_from_system().hour
    return hour >= market_hours.open and hour < market_hours.close

func _update_market():
    if not is_market_open():
        return
    # ... rest of update code
```

### Add Stock Split Events

```gdscript
# In StockMarket.gd:
func trigger_stock_split(ticker: String, ratio: int = 2):
    var company = get_company_by_ticker(ticker)
    if company:
        company.current_price /= ratio
        company.previous_price /= ratio
        # Update portfolio quantities
        if Portfolio and ticker in Portfolio.portfolio:
            Portfolio.portfolio[ticker] *= ratio
```

## License

This code is provided as an example for your game. Use and modify as needed!
