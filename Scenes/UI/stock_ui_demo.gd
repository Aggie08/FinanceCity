extends RichTextLabel

func _ready():
	StockMarket.market_updated.connect(_update_display)
	_update_display()

func _update_display():
	var companies = StockMarket.get_all_companies()
	var ticker_text = ""
	
	for company in companies:
		var color = "green" if company.is_rising() else "red"
		ticker_text += "[color=%s]%s: $%.2f[/color]  " % [
			color,
			company.ticker,
			company.current_price
		]
	
	text = ticker_text
