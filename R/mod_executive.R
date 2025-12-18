## mod_executive.R
## Executive Overview with modern Appsilon styling

mod_executive_ui <- function(id) {
  ns <- NS(id)
  
  tagList(
    
    # Header
    div(style = "margin-bottom: 32px;",
      h1("Executive Overview", class = "page-title"),
      p("High-level performance metrics and key trends", class = "page-subtitle")
    ),
    
    
    # Executive takeaway (stakeholder-ready)
    div(class = "ui message", style = "border-left: 4px solid #1f4e79; margin-top: 8px; margin-bottom: 24px;",
      div(style="font-weight:700; margin-bottom:6px;", "Takeaway"),
      div(style="color:#2d3748; margin-bottom:0px;",
        "Core service reliability remains strong (92.8% on-time), while recent softness in journey volume (-4.1% MoM) and sub-benchmark digital adoption indicate near-term opportunities in demand stimulation and channel migration."
      )
    ),

# KPI Cards with info tooltips
    div(class = "ui four column stackable grid",
      
      # Total Journeys
      div(class = "column",
        div(class = "stat-card primary",
          div(class = "stat-label", 
            "Total Journeys",
            tags$i(class = "info circle icon info-icon",
                   title = "Total number of train journeys in the dataset (Jan-Apr 2024)")
          ),
          div(class = "stat-value", style = "color: #003f5c;", 
              textOutput(ns("total_journeys"))),
          div(class = "stat-subtitle", htmlOutput(ns("journeys_subtitle")))
        )
      ),
      
      # Total Revenue
      div(class = "column",
        div(class = "stat-card success",
          div(class = "stat-label", 
            "Total Revenue",
            tags$i(class = "info circle icon info-icon",
                   title = "Sum of all ticket sales revenue across all journeys")
          ),
          div(class = "stat-value", style = "color: #2ecc71;", 
              textOutput(ns("total_revenue"))),
          div(class = "stat-subtitle", htmlOutput(ns("revenue_subtitle")))
        )
      ),
      
      # On-Time Performance
      div(class = "column",
        div(class = "stat-card success",
          div(class = "stat-label", 
            "On-Time %",
            tags$i(class = "info circle icon info-icon",
                   title = "Percentage of journeys arriving on time or early")
          ),
          div(class = "stat-value", style = "color: #2ecc71;", 
              textOutput(ns("ontime_rate"))),
          div(class = "stat-subtitle", htmlOutput(ns("ontime_subtitle")))
        )
      ),
      
      # Digital Adoption
      div(class = "column",
        div(class = "stat-card primary",
          div(class = "stat-label", 
            "Digital Adoption",
            tags$i(class = "info circle icon info-icon",
                   title = "Percentage of tickets purchased through online channels")
          ),
          div(class = "stat-value", style = "color: #003f5c;", 
              textOutput(ns("digital_rate"))),
          div(class = "stat-subtitle", htmlOutput(ns("digital_subtitle")))
        )
      )
    ),
    
    # Daily Trends Chart
    div(class = "chart-container",
      div(class = "chart-title", "Daily Performance Trends"),
      div(class = "chart-subtitle", "Journey volume over time with revenue and on-time metrics"),
      ggiraph::girafeOutput(ns("trend_chart"), height = "450px")
    ),
    
    # Bottom Row
    div(class = "ui two column stackable grid",
      
      # Top Routes
      div(class = "column",
        div(class = "chart-container",
          div(class = "chart-title", "Top 5 Routes by Volume"),
          div(class = "chart-subtitle", "Most traveled routes in the network"),
          ggiraph::girafeOutput(ns("top_routes_chart"), height = "350px")
        )
      ),
      
      # Key Insights
      div(class = "column",
        div(class = "chart-container",
          div(class = "chart-title", "Key Insights"),
          div(class = "chart-subtitle", "Performance summary at a glance"),
          htmlOutput(ns("insights_panel"))
        )
      )
    )
  )
}

mod_executive_server <- function(id, data) {
  moduleServer(id, function(input, output, session) {
    
    # Calculate summary metrics (with caching)
    summary_metrics <- reactive({
      df <- data()
      
      # Split into current period (last month) vs prior period
      # Assuming April is current, March is prior
      april_data <- df %>% filter(lubridate::month(date_of_journey) == 4)
      march_data <- df %>% filter(lubridate::month(date_of_journey) == 3)
      
      # Current period metrics
      current_journeys <- nrow(april_data)
      current_revenue <- sum(april_data$revenue, na.rm = TRUE)
      current_ontime <- mean(!april_data$is_delayed, na.rm = TRUE) * 100
      current_digital <- mean(april_data$is_online, na.rm = TRUE) * 100
      
      # Prior period metrics
      prior_journeys <- nrow(march_data)
      prior_revenue <- sum(march_data$revenue, na.rm = TRUE)
      prior_ontime <- mean(!march_data$is_delayed, na.rm = TRUE) * 100
      prior_digital <- mean(march_data$is_online, na.rm = TRUE) * 100
      
      # Calculate changes
      journey_change <- if(prior_journeys > 0) ((current_journeys - prior_journeys) / prior_journeys) * 100 else 0
      revenue_change <- if(prior_revenue > 0) ((current_revenue - prior_revenue) / prior_revenue) * 100 else 0
      ontime_change <- current_ontime - prior_ontime  # Percentage point change
      digital_change <- current_digital - prior_digital  # Percentage point change
      
      list(
        # Overall metrics (full dataset)
        total_journeys = nrow(df),
        total_revenue = sum(df$revenue, na.rm = TRUE),
        ontime_rate = mean(!df$is_delayed, na.rm = TRUE) * 100,
        digital_rate = mean(df$is_online, na.rm = TRUE) * 100,
        avg_fare = mean(df$revenue, na.rm = TRUE),
        delay_rate = mean(df$is_delayed, na.rm = TRUE) * 100,
        
        # Trend indicators
        journey_change_pct = journey_change,
        revenue_change_pct = revenue_change,
        ontime_change_pct = ontime_change,
        digital_change_pct = digital_change
      )
    }) %>% bindCache(data())
    
    # KPI Outputs
    output$total_journeys <- renderText({
      format(summary_metrics()$total_journeys, big.mark = ",")
    })
    
    output$journeys_subtitle <- renderUI({
      change <- summary_metrics()$journey_change_pct
      if(abs(change) < 0.1) {
        tags$span("across 4 months")
      } else if(change > 0) {
        tags$span(
          icon("caret up", style = "color: #2ecc71;"),
          paste0("+", round(abs(change), 1), "% vs prior month")
        )
      } else {
        tags$span(
          icon("caret down", style = "color: #e74c3c;"),
          paste0(round(abs(change), 1), "% vs prior month")
        )
      }
    })
    
    output$total_revenue <- renderText({
      paste0("£", format(round(summary_metrics()$total_revenue / 1000, 0), big.mark = ","), "k")
    })
    
    output$revenue_subtitle <- renderUI({
      change <- summary_metrics()$revenue_change_pct
      avg_fare <- summary_metrics()$avg_fare
      
      if(abs(change) < 0.1) {
        tags$span(paste0("£", round(avg_fare, 2), " avg fare"))
      } else if(change > 0) {
        tags$span(
          icon("caret up", style = "color: #2ecc71;"),
          paste0("+", round(abs(change), 1), "% vs prior month")
        )
      } else {
        tags$span(
          icon("caret down", style = "color: #e74c3c;"),
          paste0(round(abs(change), 1), "% vs prior month")
        )
      }
    })
    
    output$ontime_rate <- renderText({
      paste0(round(summary_metrics()$ontime_rate, 1), "%")
    })
    
    output$ontime_subtitle <- renderUI({
      change <- summary_metrics()$ontime_change_pct
      
      if(abs(change) < 0.1) {
        tags$span(paste0(round(100 - summary_metrics()$ontime_rate, 1), "% delayed"))
      } else if(change > 0) {
        tags$span(
          icon("caret up", style = "color: #2ecc71;"),
          paste0("+", round(abs(change), 1), "pp vs prior month")
        )
      } else {
        tags$span(
          icon("caret down", style = "color: #e74c3c;"),
          paste0(round(abs(change), 1), "pp vs prior month")
        )
      }
    })
    
    output$digital_rate <- renderText({
      paste0(round(summary_metrics()$digital_rate, 1), "%")
    })
    
    output$digital_subtitle <- renderUI({
      change <- summary_metrics()$digital_change_pct
      
      if(abs(change) < 0.1) {
        tags$span(paste0(round(100 - summary_metrics()$digital_rate, 1), "% at station"))
      } else if(change > 0) {
        tags$span(
          icon("caret up", style = "color: #2ecc71;"),
          paste0("+", round(abs(change), 1), "pp vs prior month")
        )
      } else {
        tags$span(
          icon("caret down", style = "color: #e74c3c;"),
          paste0(round(abs(change), 1), "pp vs prior month")
        )
      }
    })
    
    # Daily Trends Chart (with caching)
    output$trend_chart <- ggiraph::renderGirafe({
      df <- data()
      
      daily_data <- df %>%
        group_by(date_of_journey) %>%
        summarise(
          journeys = n(),
          revenue = sum(revenue, na.rm = TRUE),
          .groups = "drop"
        )
      
      p <- ggplot(daily_data, aes(x = date_of_journey, y = journeys)) +
        geom_area_interactive(
          aes(
            tooltip = glue::glue(
              "Date: {format(date_of_journey, '%b %d, %Y')}\n",
              "Journeys: {format(journeys, big.mark = ',')}\n",
              "Revenue: £{format(round(revenue), big.mark = ',')}"
            ),
            data_id = date_of_journey
          ),
          fill = "#003f5c",
          alpha = 0.15
        ) +
        geom_line_interactive(
          aes(
            tooltip = glue::glue("Date: {format(date_of_journey, '%b %d, %Y')}\nJourneys: {format(journeys, big.mark = ',')}"),
            data_id = date_of_journey
          ),
          color = "#003f5c",
          size = 1.5
        ) +
        geom_point_interactive(
          aes(
            tooltip = glue::glue(
              "Date: {format(date_of_journey, '%b %d, %Y')}\n",
              "Journeys: {format(journeys, big.mark = ',')}\n",
              "Revenue: £{format(round(revenue), big.mark = ',')}"
            ),
            data_id = date_of_journey
          ),
          color = "#003f5c",
          size = 2.5
        ) +
        scale_y_continuous(
          name = "Daily Journeys",
          labels = scales::comma,
          expand = expansion(mult = c(0, 0.1))
        ) +
        scale_x_date(date_breaks = "2 weeks", date_labels = "%b %d") +
        labs(x = NULL, title = NULL) +
        theme_minimal(base_size = 14) +
        theme(
          panel.grid.minor = element_blank(),
          plot.margin = margin(10, 10, 10, 10),
          axis.title = element_text(size = 13, face = "bold", color = "#2d3748"),
          axis.text = element_text(color = "#4a5568")
        )
      
      ggiraph::girafe(
        ggobj = p,
        width_svg = 11,
        height_svg = 5.5,
        options = list(
          ggiraph::opts_hover(css = "fill:#bc5090;opacity:0.9;cursor:pointer;"),
          ggiraph::opts_sizing(rescale = TRUE)
        )
      )
    }) %>% bindCache(data())
    
    # Top Routes Chart (with caching)
    output$top_routes_chart <- ggiraph::renderGirafe({
      df <- data()
      
      top_routes <- df %>%
        count(route, sort = TRUE) %>%
        head(5) %>%
        mutate(route = forcats::fct_reorder(route, n))
      
      p <- ggplot(top_routes, aes(x = n, y = route)) +
        geom_col_interactive(
          aes(
            tooltip = glue::glue("{route}\n{format(n, big.mark = ',')} journeys"),
            data_id = route
          ),
          fill = "#003f5c",
          width = 0.7
        ) +
        scale_x_continuous(labels = scales::comma, expand = expansion(mult = c(0, 0.1))) +
        labs(x = "Number of Journeys", y = NULL, title = NULL) +
        theme_minimal(base_size = 13) +
        theme(
          panel.grid.major.y = element_blank(),
          panel.grid.minor = element_blank(),
          plot.margin = margin(10, 10, 10, 10),
          axis.title = element_text(size = 12, face = "bold", color = "#2d3748"),
          axis.text = element_text(color = "#4a5568")
        )
      
      ggiraph::girafe(
        ggobj = p,
        width_svg = 7,
        height_svg = 4.5,
        options = list(
          ggiraph::opts_hover(css = "fill:#bc5090;cursor:pointer;"),
          ggiraph::opts_sizing(rescale = TRUE)
        )
      )
    }) %>% bindCache(data())
    
    # Insights Panel
    output$insights_panel <- renderUI({
      metrics <- summary_metrics()
      
      HTML(paste0(
        "<div style='padding: 0;'>",
        
        "<div style='padding: 20px; margin-bottom: 16px; background: #f7fafc; border-radius: 8px; border-left: 4px solid #003f5c;'>",
        "<div style='font-size: 24px; margin-bottom: 8px;'>📊</div>",
        "<strong>Network Activity:</strong> ",
        format(metrics$total_journeys, big.mark = ","),
        " journeys generated £",
        format(round(metrics$total_revenue / 1000, 0), big.mark = ","),
        "k in revenue",
        "</div>",
        
        "<div style='padding: 20px; margin-bottom: 16px; background: #f7fafc; border-radius: 8px; border-left: 4px solid #2ecc71;'>",
        "<div style='font-size: 24px; margin-bottom: 8px;'>⏱️</div>",
        "<strong>Reliability:</strong> ",
        round(metrics$ontime_rate, 1), "% on-time performance with ",
        round(metrics$delay_rate, 1), "% delay rate",
        "</div>",
        
        "<div style='padding: 20px; margin-bottom: 16px; background: #f7fafc; border-radius: 8px; border-left: 4px solid #3498db;'>",
        "<div style='font-size: 24px; margin-bottom: 8px;'>💰</div>",
        "<strong>Average Fare:</strong> £",
        round(metrics$avg_fare, 2),
        " per journey across all ticket types",
        "</div>",
        
        "<div style='padding: 20px; background: #f7fafc; border-radius: 8px; border-left: 4px solid #003f5c;'>",
        "<div style='font-size: 24px; margin-bottom: 8px;'>📱</div>",
        "<strong>Digital Shift:</strong> ",
        round(metrics$digital_rate, 1), "% of tickets purchased online",
        "</div>",
        
        "</div>"
      ))
    })
  })
}
