extends Node

# Configuration
@export var update_interval: float = 60.0  # Time between price updates (seconds)
@export var min_companies: int = 1
@export var max_companies: int = 5
@export var min_volatility: float = 0.02  # Minimum price change percentage
@export var max_volatility: float = 0.15  # Maximum price change percentage

# Company data structure
class Company:
	var name: String
	var ticker: String  # Stock symbol (e.g., "TECH", "FOOD")
	var current_price: float
	var previous_price: float
	var initial_price: float
	var sector: String
	var volatility: float  # How much this stock fluctuates
	var trend: float  # Current trend (-1.0 to 1.0, negative = bearish, positive = bullish)
	var price_history: Array[float] = []
	var max_history: int = 100
	
	func _init(p_name: String, p_ticker: String, p_price: float, p_sector: String, p_volatility: float):
		name = p_name
		ticker = p_ticker
		current_price = p_price
		previous_price = p_price
		initial_price = p_price
		sector = p_sector
		volatility = p_volatility
		trend = randf_range(-0.3, 0.3)
		price_history.append(p_price)
	
	func update_price(new_price: float):
		previous_price = current_price
		current_price = new_price
		price_history.append(new_price)
		
		# Keep history limited
		if price_history.size() > max_history:
			price_history.pop_front()
	
	func get_price_change() -> float:
		return current_price - previous_price
	
	func get_price_change_percent() -> float:
		if previous_price == 0:
			return 0.0
		return ((current_price - previous_price) / previous_price) * 100.0
	
	func get_total_change_percent() -> float:
		if initial_price == 0:
			return 0.0
		return ((current_price - initial_price) / initial_price) * 100.0
	
	func is_rising() -> bool:
		return current_price > previous_price
	
	func is_falling() -> bool:
		return current_price < previous_price

# Company name components
var company_prefixes = [
	"Global", "United", "Mega", "Super", "Prime", "Elite", "Royal", 
	"Crown", "Alpha", "Beta", "Omega", "Stellar", "Cosmic", "Quantum",
	"Fusion", "Nexus", "Apex", "Vertex", "Zenith", "Summit"
]

var company_suffixes = [
	"Tech", "Corp", "Industries", "Dynamics", "Systems", "Solutions",
	"Enterprises", "Group", "Holdings", "International", "Innovations",
	"Labs", "Works", "Digital", "Networks", "Studios", "Games"
]

var sector_types = [
	"Technology",
	"Finance",
	"Healthcare",
	"Energy",
	"Consumer Goods",
	"Manufacturing",
	"Entertainment",
	"Food & Beverage",
	"Retail",
	"Transportation"
]

# Market data
var companies: Array[Company] = []
var market_trend: float = 0.0  # Overall market sentiment
var update_timer: Timer
var is_market_open: bool = true

# Signals
signal market_updated
signal company_added(company: Company)
signal price_changed(company: Company, old_price: float, new_price: float)
signal market_crashed  # Significant market downturn
signal market_boom  # Significant market upturn

func _start():
	randomize()
	_generate_companies()
	_setup_update_timer()
	print("Stock Market initialized with %d companies" % companies.size())

func _setup_update_timer():
	update_timer = Timer.new()
	update_timer.wait_time = update_interval
	update_timer.timeout.connect(_update_market)
	add_child(update_timer)
	update_timer.start()

func _generate_companies():
	var num_companies = randi_range(min_companies, max_companies)
	var used_names: Array[String] = []
	var used_tickers: Array[String] = []
	
	for i in range(num_companies):
		var company_name = _generate_unique_company_name(used_names)
		var ticker = _generate_unique_ticker(company_name, used_tickers)
		var sector = sector_types[randi() % sector_types.size()]
		var initial_price = randf_range(10.0, 500.0)
		var volatility = randf_range(min_volatility, max_volatility)
		
		var company = Company.new(company_name, ticker, initial_price, sector, volatility)
		companies.append(company)
		used_names.append(company_name)
		used_tickers.append(ticker)
		
		emit_signal("company_added", company)

func _generate_unique_company_name(used_names: Array[String]) -> String:
	var attempts = 0
	while attempts < 100:
		var prefix = company_prefixes[randi() % company_prefixes.size()]
		var suffix = company_suffixes[randi() % company_suffixes.size()]
		var name = prefix + " " + suffix
		
		if name not in used_names:
			return name
		attempts += 1
	
	# Fallback with number
	return "Company %d" % randi()

func _generate_unique_ticker(company_name: String, used_tickers: Array[String]) -> String:
	# Try to create ticker from company name
	var words = company_name.split(" ")
	var ticker = ""
	
	for word in words:
		if word.length() > 0:
			ticker += word.substr(0, min(2, word.length())).to_upper()
	
	# If ticker already used, add random letter
	var original_ticker = ticker
	var attempts = 0
	while ticker in used_tickers and attempts < 26:
		ticker = original_ticker + char(65 + randi() % 26)
		attempts += 1
	
	return ticker

func _update_market():
	if not is_market_open:
		return
	
	# Update overall market trend (slowly shifts over time)
	market_trend += randf_range(-0.1, 0.1)
	market_trend = clamp(market_trend, -1.0, 1.0)
	
	# Check for market events
	var avg_change = 0.0
	
	# Update each company's stock price
	for company in companies:
		var old_price = company.current_price
		
		# Update company trend
		company.trend += randf_range(-0.2, 0.2)
		company.trend = clamp(company.trend, -1.0, 1.0)
		
		# Calculate price change
		var base_change = randf_range(-company.volatility, company.volatility)
		var trend_influence = (company.trend + market_trend) * 0.5 * company.volatility
		var total_change = base_change + trend_influence
		
		# Apply change
		var new_price = company.current_price * (1.0 + total_change)
		new_price = max(1.0, new_price)  # Prevent prices from going to zero
		
		company.update_price(new_price)
		avg_change += company.get_price_change_percent()
		
		emit_signal("price_changed", company, old_price, new_price)
	
	# Check for market events
	avg_change /= companies.size()
	if avg_change < -5.0:
		emit_signal("market_crashed")
	elif avg_change > 5.0:
		emit_signal("market_boom")
	
	emit_signal("market_updated")

func get_company_by_ticker(ticker: String) -> Company:
	for company in companies:
		if company.ticker == ticker:
			return company
	return null

func get_company_by_name(name: String) -> Company:
	for company in companies:
		if company.name == name:
			return company
	return null

func get_companies_by_sector(sector: String) -> Array[Company]:
	var result: Array[Company] = []
	for company in companies:
		if company.sector == sector:
			result.append(company)
	return result

func get_top_performers(count: int = 3) -> Array[Company]:
	var sorted = companies.duplicate()
	sorted.sort_custom(func(a, b): return a.get_price_change_percent() > b.get_price_change_percent())
	return sorted.slice(0, min(count, sorted.size()))

func get_worst_performers(count: int = 3) -> Array[Company]:
	var sorted = companies.duplicate()
	sorted.sort_custom(func(a, b): return a.get_price_change_percent() < b.get_price_change_percent())
	return sorted.slice(0, min(count, sorted.size()))

func get_all_companies() -> Array[Company]:
	return companies.duplicate()

func get_market_summary() -> Dictionary:
	var total_value = 0.0
	var rising_count = 0
	var falling_count = 0
	var avg_change = 0.0
	
	for company in companies:
		total_value += company.current_price
		if company.is_rising():
			rising_count += 1
		elif company.is_falling():
			falling_count += 1
		avg_change += company.get_price_change_percent()
	
	return {
		"total_companies": companies.size(),
		"total_market_value": total_value,
		"average_change": avg_change / companies.size() if companies.size() > 0 else 0.0,
		"rising_stocks": rising_count,
		"falling_stocks": falling_count,
		"stable_stocks": companies.size() - rising_count - falling_count,
		"market_trend": market_trend
	}

func set_update_interval(new_interval: float):
	update_interval = max(0.1, new_interval)
	if update_timer:
		update_timer.wait_time = update_interval

func pause_market():
	is_market_open = false

func resume_market():
	is_market_open = true

func toggle_market():
	is_market_open = !is_market_open

func reset_market():
	companies.clear()
	market_trend = 0.0
	_generate_companies()
	emit_signal("market_updated")

func add_custom_company(name: String, ticker: String, initial_price: float, sector: String, volatility: float = 0.05):
	var company = Company.new(name, ticker, initial_price, sector, volatility)
	companies.append(company)
	emit_signal("company_added", company)
	return company

func trigger_market_crash():
	"""Force a market crash event"""
	market_trend = -0.8
	for company in companies:
		company.trend = randf_range(-0.9, -0.4)

func trigger_market_boom():
	"""Force a market boom event"""
	market_trend = 0.8
	for company in companies:
		company.trend = randf_range(0.4, 0.9)

func simulate_news_event(affected_ticker: String, impact: float):
	"""Simulate a news event affecting a specific company
	impact: -1.0 (very bad) to 1.0 (very good)"""
	var company = get_company_by_ticker(affected_ticker)
	if company:
		company.trend = clamp(company.trend + impact, -1.0, 1.0)
		var immediate_change = impact * company.volatility * randf_range(2.0, 5.0)
		var new_price = company.current_price * (1.0 + immediate_change)
		company.update_price(max(1.0, new_price))
		emit_signal("price_changed", company, company.previous_price, new_price)
