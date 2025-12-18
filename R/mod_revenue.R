## mod_revenue.R
## Revenue Intelligence - Modern Appsilon styling

mod_revenue_ui <- function(id) {
  ns <- NS(id)
  
  tagList(
    div(style = "margin-bottom: 32px;",
      h1("Revenue Intelligence", class = "page-title"),
      p("Pricing strategy, booking patterns, and revenue optimization insights", class = "page-subtitle")
    ),
    
    
    # Revenue takeaway (stakeholder-ready)
    div(class = "ui message", style = "border-left: 4px solid #2c7a4b; margin-top: 8px; margin-bottom: 24px;",
      div(style="font-weight:700; margin-bottom:6px;", "Takeaway"),
      div(style="color:#2d3748; margin-bottom:0px;", "Revenue is driven primarily by peak-time travel and a concentrated set of core routes, while advance bookings remain low despite a sizable peak premium, indicating potential for improved demand capture.")
    ),

# KPI Cards
    div(class = "ui four column stackable grid",
      div(class = "column",
        div(class = "stat-card primary",
          div(class = "stat-label", 
            "Average Fare",
            tags$i(class = "info circle icon info-icon",
                   title = "Mean ticket price across all journeys")
          ),
          div(class = "stat-value", style = "color: #003f5c;", textOutput(ns("avg_fare"))),
          div(class = "stat-subtitle", "per journey")
        )
      ),
      div(class = "column",
        div(class = "stat-card success",
          div(class = "stat-label", 
            "Advance Bookings",
            tags$i(class = "info circle icon info-icon",
                   title = "Percentage of tickets booked more than 1 day in advance")
          ),
          div(class = "stat-value", style = "color: #2ecc71;", textOutput(ns("advance_rate"))),
          div(class = "stat-subtitle", textOutput(ns("advance_subtitle")))
        )
      ),
      div(class = "column",
        div(class = "stat-card warning",
          div(class = "stat-label", 
            "Peak Premium",
            tags$i(class = "info circle icon info-icon",
                   title = "Price difference between peak and off-peak fares")
          ),
          div(class = "stat-value", style = "color: #f39c12;", textOutput(ns("peak_premium"))),
          div(class = "stat-subtitle", "vs off-peak")
        )
      ),
      div(class = "column",
        div(class = "stat-card primary",
          div(class = "stat-label", 
            "Digital Revenue",
            tags$i(class = "info circle icon info-icon",
                   title = "Percentage of revenue from online ticket sales")
          ),
          div(class = "stat-value", style = "color: #003f5c;", textOutput(ns("digital_revenue"))),
          div(class = "stat-subtitle", textOutput(ns("digital_subtitle")))
        )
      )
    ),
    
    # Charts row 1
    div(class = "ui two column stackable grid",
      div(class = "column",
        div(class = "chart-container",
          div(class = "chart-title", "Booking Window Analysis"),
          div(class = "chart-subtitle", "How advance booking affects volume"),
          ggiraph::girafeOutput(ns("booking_window_chart"), height = "400px")
        )
      ),
      div(class = "column",
        div(class = "chart-container",
          div(class = "chart-title", "Revenue by Time Period"),
          div(class = "chart-subtitle", "When do we generate most revenue?"),
          ggiraph::girafeOutput(ns("time_period_revenue_chart"), height = "400px")
        )
      )
    ),
    
    # Charts row 2
    div(class = "ui two column stackable grid",
      div(class = "column",
        div(class = "chart-container",
          div(class = "chart-title", "Price Distribution"),
          div(class = "chart-subtitle", "Ticket price categories"),
          ggiraph::girafeOutput(ns("price_distribution_chart"), height = "400px")
        )
      ),
      div(class = "column",
        div(class = "chart-container",
          div(class = "chart-title", "Channel Performance"),
          div(class = "chart-subtitle", "Online vs Station comparison"),
          ggiraph::girafeOutput(ns("channel_comparison_chart"), height = "400px")
        )
      )
    ),
    
    # Route Revenue chart
    div(class = "chart-container",
      div(class = "chart-title", "Route Revenue Performance"),
      div(class = "chart-subtitle", "Top 10 routes by total revenue"),
      ggiraph::girafeOutput(ns("route_revenue_chart"), height = "450px")
    ),
    
    # Table
    div(class = "chart-container",
      div(class = "chart-title", "Route-Level Revenue Details"),
      reactable::reactableOutput(ns("revenue_table"))
    )
  )
}

mod_revenue_server <- function(id, data) {
  moduleServer(id, function(input, output, session) {
    
    output$avg_fare <- renderText(paste0("£", format(round(mean(data()$revenue, na.rm = TRUE), 2), nsmall = 2)))
    output$advance_rate <- renderText(paste0(round(mean(data()$days_in_advance > 1, na.rm = TRUE) * 100, 1), "%"))
    output$advance_subtitle <- renderText(paste0(format(sum(data()$days_in_advance > 1, na.rm = TRUE), big.mark = ","), " bookings"))
    
    output$peak_premium <- renderText({
      peak_avg <- mean(data()$revenue[data()$time_period %in% c("Morning Peak", "Evening Peak")], na.rm = TRUE)
      offpeak_avg <- mean(data()$revenue[!data()$time_period %in% c("Morning Peak", "Evening Peak")], na.rm = TRUE)
      paste0("+", round(((peak_avg - offpeak_avg) / offpeak_avg) * 100, 1), "%")
    })
    
    output$digital_revenue <- renderText(paste0(round((sum(data()$revenue[data()$is_online], na.rm = TRUE) / sum(data()$revenue, na.rm = TRUE)) * 100, 1), "%"))
    output$digital_subtitle <- renderText(paste0("£", format(round(sum(data()$revenue[data()$is_online], na.rm = TRUE) / 1000, 0), big.mark = ","), "k online"))
    
    # Charts (condensed for space)
    output$booking_window_chart <- ggiraph::renderGirafe({
      booking_data <- data() %>% filter(!is.na(booking_category)) %>% count(booking_category) %>% rename(journeys = n) %>%
        mutate(booking_category = factor(booking_category, levels = c("Same Day", "Advance (1-7 days)", "Far Advance (8+ days)"))) %>%
        filter(!is.na(booking_category))
      
      p <- ggplot(booking_data, aes(x = booking_category, y = journeys)) +
        geom_col_interactive(aes(tooltip = glue::glue("{booking_category}\n{format(journeys, big.mark = ',')} journeys"), data_id = booking_category),
          fill = "#003f5c", width = 0.7) +
        scale_y_continuous(labels = scales::comma, expand = expansion(mult = c(0, 0.15))) +
        labs(x = NULL, y = "Journeys") + theme_minimal(base_size = 13) +
        theme(panel.grid.major.x = element_blank(), panel.grid.minor = element_blank())
      ggiraph::girafe(ggobj = p, width_svg = 6, height_svg = 5,
        options = list(ggiraph::opts_hover(css = "fill:#bc5090;cursor:pointer;"), ggiraph::opts_sizing(rescale = TRUE)))
    })
    
    output$time_period_revenue_chart <- ggiraph::renderGirafe({
      period_data <- data() %>% filter(!is.na(time_period)) %>% group_by(time_period) %>%
        summarise(revenue = sum(revenue, na.rm = TRUE), .groups = "drop")
      
      p <- ggplot(period_data, aes(x = time_period, y = revenue)) +
        geom_col_interactive(aes(tooltip = glue::glue("{time_period}\n£{format(round(revenue), big.mark = ',')}"), data_id = time_period),
          fill = "#003f5c", width = 0.7) +
        scale_y_continuous(labels = scales::dollar_format(prefix = "£", big.mark = ","), expand = expansion(mult = c(0, 0.15))) +
        labs(x = NULL, y = "Revenue") + theme_minimal(base_size = 13) +
        theme(panel.grid.major.x = element_blank(), panel.grid.minor = element_blank(), axis.text.x = element_text(angle = 45, hjust = 1))
      ggiraph::girafe(ggobj = p, width_svg = 6, height_svg = 5,
        options = list(ggiraph::opts_hover(css = "fill:#bc5090;cursor:pointer;"), ggiraph::opts_sizing(rescale = TRUE)))
    })
    
    output$price_distribution_chart <- ggiraph::renderGirafe({
      price_data <- data() %>%
        mutate(price_category = case_when(revenue < 15 ~ "Budget", revenue < 25 ~ "Standard", revenue < 40 ~ "Premium", TRUE ~ "High Value")) %>%
        count(price_category) %>% rename(journeys = n) %>%
        mutate(price_category = factor(price_category, levels = c("Budget", "Standard", "Premium", "High Value")))
      
      p <- ggplot(price_data, aes(x = price_category, y = journeys)) +
        geom_col_interactive(aes(tooltip = glue::glue("{price_category}\n{format(journeys, big.mark = ',')} journeys"), data_id = price_category),
          fill = "#003f5c", width = 0.7) +
        scale_y_continuous(labels = scales::comma, expand = expansion(mult = c(0, 0.15))) +
        labs(x = NULL, y = "Journeys") + theme_minimal(base_size = 13) +
        theme(panel.grid.major.x = element_blank(), panel.grid.minor = element_blank())
      ggiraph::girafe(ggobj = p, width_svg = 6, height_svg = 5,
        options = list(ggiraph::opts_hover(css = "fill:#bc5090;cursor:pointer;"), ggiraph::opts_sizing(rescale = TRUE)))
    })
    
    output$channel_comparison_chart <- ggiraph::renderGirafe({
      channel_data <- data() %>% mutate(channel = ifelse(is_online, "Online", "Station")) %>%
        group_by(channel) %>% summarise(journeys = n(), revenue = sum(revenue, na.rm = TRUE), avg_price = mean(revenue, na.rm = TRUE), .groups = "drop") %>%
        pivot_longer(cols = c(journeys, revenue, avg_price), names_to = "metric", values_to = "value") %>%
        mutate(metric = factor(metric, levels = c("journeys", "revenue", "avg_price"), labels = c("Journeys", "Revenue (£)", "Avg Price (£)")))
      
      p <- ggplot(channel_data, aes(x = metric, y = value, fill = channel)) +
        geom_col_interactive(aes(tooltip = glue::glue("{channel}\n{metric}: {ifelse(metric == 'Journeys', format(round(value), big.mark = ','), paste0('£', round(value, 2)))}"),
          data_id = paste(channel, metric)), position = "dodge", width = 0.7) +
        scale_fill_manual(values = c("Online" = "#003f5c", "Station" = "#95a5a6")) +
        scale_y_continuous(labels = scales::comma, expand = expansion(mult = c(0, 0.15))) +
        labs(x = NULL, y = "Value", fill = "Channel") + theme_minimal(base_size = 13) +
        theme(legend.position = "top", panel.grid.major.x = element_blank(), panel.grid.minor = element_blank())
      ggiraph::girafe(ggobj = p, width_svg = 6, height_svg = 5,
        options = list(ggiraph::opts_hover(css = "opacity:0.8;cursor:pointer;"), ggiraph::opts_sizing(rescale = TRUE)))
    })
    
    output$route_revenue_chart <- ggiraph::renderGirafe({
      route_data <- data() %>% group_by(route) %>%
        summarise(revenue = sum(revenue, na.rm = TRUE), avg_price = mean(revenue, na.rm = TRUE), .groups = "drop") %>%
        arrange(desc(revenue)) %>% head(10) %>% mutate(route = forcats::fct_reorder(route, revenue))
      
      p <- ggplot(route_data, aes(x = revenue, y = route, fill = avg_price)) +
        geom_col_interactive(aes(tooltip = glue::glue("{route}\n£{format(round(revenue), big.mark = ',')}\nAvg: £{round(avg_price, 2)}"), data_id = route), width = 0.7) +
        scale_fill_gradient(low = "#95a5a6", high = "#003f5c", name = "Avg Fare") +
        scale_x_continuous(labels = scales::dollar_format(prefix = "£", big.mark = ","), expand = expansion(mult = c(0, 0.1))) +
        labs(x = "Revenue", y = NULL) + theme_minimal(base_size = 13) +
        theme(legend.position = "right", panel.grid.major.y = element_blank(), panel.grid.minor = element_blank())
      ggiraph::girafe(ggobj = p, width_svg = 10, height_svg = 5.5,
        options = list(ggiraph::opts_hover(css = "opacity:0.8;cursor:pointer;"), ggiraph::opts_sizing(rescale = TRUE)))
    })
    
    output$revenue_table <- reactable::renderReactable({
      route_metrics <- data() %>% group_by(route) %>%
        summarise(journeys = n(), revenue = sum(revenue, na.rm = TRUE), avg_fare = mean(revenue, na.rm = TRUE),
          digital_pct = mean(is_online, na.rm = TRUE) * 100, .groups = "drop") %>% arrange(desc(revenue))
      
      reactable::reactable(route_metrics,
        columns = list(
          route = reactable::colDef(name = "Route", minWidth = 200),
          journeys = reactable::colDef(name = "Journeys", format = reactable::colFormat(separators = TRUE), align = "right"),
          revenue = reactable::colDef(name = "Revenue", format = reactable::colFormat(prefix = "£", separators = TRUE, digits = 0), align = "right"),
          avg_fare = reactable::colDef(name = "Avg Fare", format = reactable::colFormat(prefix = "£", digits = 2), align = "right"),
          digital_pct = reactable::colDef(name = "Digital %", format = reactable::colFormat(suffix = "%", digits = 1), align = "right")
        ),
        searchable = TRUE, defaultPageSize = 10, striped = TRUE, highlight = TRUE
      )
    })
  })
}
