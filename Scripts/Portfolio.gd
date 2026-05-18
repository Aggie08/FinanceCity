extends Node

# Player data
var cash: float = 10000.0  # Starting cash
var portfolio: Dictionary = {}  # ticker -> quantity owned

# Transaction history
class Transaction:
	var timestamp: float
	var ticker: String
	var company_name: String
	var type: String  # "BUY" or "SELL"
	var quantity: int
	var price_per_share: float
	var total_value: float
	
	func _init(p_ticker: String, p_name: String, p_type: String, p_qty: int, p_price: float):
		timestamp = Time.get_unix_time_from_system()
		ticker = p_ticker
		company_name = p_name
		type = p_type
		quantity = p_qty
		price_per_share = p_price
		total_value = p_qty * p_price

var transaction_history: Array[Transaction] = []

# Signals
signal cash_changed(new_amount: float)
signal stock_bought(ticker: String, quantity: int, price: float)
signal stock_sold(ticker: String, quantity: int, price: float)
signal transaction_failed(reason: String)

func _ready():
	print("Portfolio Manager initialized with $%.2f" % cash)

func buy_stock(ticker: String, quantity: int) -> bool:
	var company = StockMarket.get_company_by_ticker(ticker)
	if not company:
		emit_signal("transaction_failed", "Company not found")
		return false
	
	var total_cost = company.current_price * quantity
	
	if total_cost > cash:
		emit_signal("transaction_failed", "Insufficient funds")
		return false
	
	if quantity <= 0:
		emit_signal("transaction_failed", "Invalid quantity")
		return false
	
	# Execute purchase
	cash -= total_cost
	
	if ticker in portfolio:
		portfolio[ticker] += quantity
	else:
		portfolio[ticker] = quantity
	
	# Record transaction
	var transaction = Transaction.new(ticker, company.name, "BUY", quantity, company.current_price)
	transaction_history.append(transaction)
	
	emit_signal("cash_changed", cash)
	emit_signal("stock_bought", ticker, quantity, company.current_price)
	
	print("Bought %d shares of %s at $%.2f each (Total: $%.2f)" % [quantity, ticker, company.current_price, total_cost])
	return true

func sell_stock(ticker: String, quantity: int) -> bool:
	var company = StockMarket.get_company_by_ticker(ticker)
	if not company:
		emit_signal("transaction_failed", "Company not found")
		return false
	
	if ticker not in portfolio:
		emit_signal("transaction_failed", "You don't own any shares of this company")
		return false
	
	if portfolio[ticker] < quantity:
		emit_signal("transaction_failed", "You don't own enough shares")
		return false
	
	if quantity <= 0:
		emit_signal("transaction_failed", "Invalid quantity")
		return false
	
	# Execute sale
	var total_value = company.current_price * quantity
	cash += total_value
	portfolio[ticker] -= quantity
	
	# Remove from portfolio if quantity reaches 0
	if portfolio[ticker] == 0:
		portfolio.erase(ticker)
	
	# Record transaction
	var transaction = Transaction.new(ticker, company.name, "SELL", quantity, company.current_price)
	transaction_history.append(transaction)
	
	emit_signal("cash_changed", cash)
	emit_signal("stock_sold", ticker, quantity, company.current_price)
	
	print("Sold %d shares of %s at $%.2f each (Total: $%.2f)" % [quantity, ticker, company.current_price, total_value])
	return true

func get_portfolio_value() -> float:
	var total = cash
	
	for ticker in portfolio.keys():
		var company = StockMarket.get_company_by_ticker(ticker)
		if company:
			total += company.current_price * portfolio[ticker]
	
	return total

func get_stock_value(ticker: String) -> float:
	if ticker not in portfolio:
		return 0.0
	
	var company = StockMarket.get_company_by_ticker(ticker)
	if not company:
		return 0.0
	
	return company.current_price * portfolio[ticker]

func get_stock_profit_loss(ticker: String) -> float:
	if ticker not in portfolio:
		return 0.0
	
	var company = StockMarket.get_company_by_ticker(ticker)
	if not company:
		return 0.0
	
	# Calculate average purchase price from transaction history
	var total_bought = 0
	var total_cost = 0.0
	
	for transaction in transaction_history:
		if transaction.ticker == ticker and transaction.type == "BUY":
			total_bought += transaction.quantity
			total_cost += transaction.total_value
	
	if total_bought == 0:
		return 0.0
	
	var avg_purchase_price = total_cost / total_bought
	var current_value = company.current_price * portfolio[ticker]
	var cost_basis = avg_purchase_price * portfolio[ticker]
	
	return current_value - cost_basis

func get_portfolio_summary() -> Dictionary:
	var holdings = []
	var total_invested = 0.0
	var current_value = 0.0
	
	for ticker in portfolio.keys():
		var company = StockMarket.get_company_by_ticker(ticker)
		if company:
			var quantity = portfolio[ticker]
			var value = company.current_price * quantity
			var profit_loss = get_stock_profit_loss(ticker)
			
			holdings.append({
				"ticker": ticker,
				"name": company.name,
				"quantity": quantity,
				"current_price": company.current_price,
				"value": value,
				"profit_loss": profit_loss
			})
			
			current_value += value
	
	# Calculate total invested from buy transactions
	for transaction in transaction_history:
		if transaction.type == "BUY":
			total_invested += transaction.total_value
		else:
			total_invested -= transaction.total_value
	
	return {
		"cash": cash,
		"holdings_value": current_value,
		"total_value": cash + current_value,
		"total_invested": total_invested,
		"total_profit_loss": (cash + current_value) - (10000.0),  # Assuming 10000 starting cash
		"holdings": holdings
	}

func get_transaction_history(limit: int = -1) -> Array[Transaction]:
	if limit < 0:
		return transaction_history.duplicate()
	
	var start_index = max(0, transaction_history.size() - limit)
	return transaction_history.slice(start_index)

func owns_stock(ticker: String) -> bool:
	return ticker in portfolio and portfolio[ticker] > 0

func get_owned_quantity(ticker: String) -> int:
	if ticker in portfolio:
		return portfolio[ticker]
	return 0

func can_afford(ticker: String, quantity: int) -> bool:
	var company = StockMarket.get_company_by_ticker(ticker)
	if not company:
		return false
	
	var total_cost = company.current_price * quantity
	return total_cost <= cash

func reset_portfolio():
	cash = 10000.0
	portfolio.clear()
	transaction_history.clear()
	emit_signal("cash_changed", cash)
	print("Portfolio reset")

func add_cash(amount: float):
	cash += amount
	emit_signal("cash_changed", cash)

func get_best_performing_stock() -> Dictionary:
	var best = null
	var best_profit = -INF
	
	for ticker in portfolio.keys():
		var profit = get_stock_profit_loss(ticker)
		if profit > best_profit:
			best_profit = profit
			best = ticker
	
	if best:
		var company = StockMarket.get_company_by_ticker(best)
		return {
			"ticker": best,
			"name": company.name if company else "Unknown",
			"profit": best_profit
		}
	
	return {}

func get_worst_performing_stock() -> Dictionary:
	var worst = null
	var worst_profit = INF
	
	for ticker in portfolio.keys():
		var profit = get_stock_profit_loss(ticker)
		if profit < worst_profit:
			worst_profit = profit
			worst = ticker
	
	if worst:
		var company = StockMarket.get_company_by_ticker(worst)
		return {
			"ticker": worst,
			"name": company.name if company else "Unknown",
			"profit": worst_profit
		}
	
	return {}
