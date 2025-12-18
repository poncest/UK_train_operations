## mod_operations.R
## Operations Analytics - Modern layout with info tooltips

mod_operations_ui <- function(id) {
  ns <- NS(id)
  
  tagList(
    div(style = "margin-bottom: 32px;",
      h1("Operations Analytics", class = "page-title"),
      p("Delay patterns, route performance, and operational efficiency metrics", class = "page-subtitle")
    ),
    
    
    # Operations takeaway (stakeholder-ready)
    div(class = "ui message", style = "border-left: 4px solid #8c4a2f; margin-top: 8px; margin-bottom: 24px;",
      div(style="font-weight:700; margin-bottom:6px;", "Takeaway"),
      div(style="color:#2d3748; margin-bottom:0px;", "Operational risk is concentrated in peak periods and driven by a small number of high-impact routes, suggesting that targeted intervention could meaningfully improve overall performance.")
    ),

# KPIs and Filter in one row
    div(class = "ui stackable grid",
      # KPIs - 4 columns
      div(class = "four wide column",
        div(class = "stat-card danger",
          div(class = "stat-label", 
            "Delay Rate",
            tags$i(class = "info circle icon info-icon",
                   title = "Percentage of all journeys that experienced delays")
          ),
          div(class = "stat-value", style = "color: #e74c3c;", textOutput(ns("delay_rate"))),
          div(class = "stat-subtitle", textOutput(ns("delayed_journeys")))
        )
      ),
      div(class = "four wide column",
        div(class = "stat-card warning",
          div(class = "stat-label", 
            "Avg Delay",
            tags$i(class = "info circle icon info-icon",
                   title = "Average delay duration for delayed trains only")
          ),
          div(class = "stat-value", style = "color: #f39c12;", textOutput(ns("avg_delay"))),
          div(class = "stat-subtitle", "when delayed")
        )
      ),
      div(class = "four wide column",
        div(class = "stat-card primary",
          div(class = "stat-label", 
            "Top Delay",
            tags$i(class = "info circle icon info-icon",
                   title = "Most common cause of delays in the selected period")
          ),
          div(class = "stat-value", style = "color: #003f5c;", textOutput(ns("top_delay_reason"))),
          div(class = "stat-subtitle", textOutput(ns("top_delay_pct")))
        )
      ),
      div(class = "four wide column",
        div(class = "chart-container", style = "padding: 24px;",
          div(class = "stat-label", "Time Period"),
          selectInput(ns("time_filter"), NULL,
            choices = c("All Periods", "Morning Peak", "Evening Peak", "Off-Peak Day", "Off-Peak Evening", "Night"),
            selected = "All Periods", width = "100%"
          )
        )
      )
    ),
    
    # Charts row 1
    div(class = "ui two column stackable grid",
      div(class = "column",
        div(class = "chart-container",
          div(class = "chart-title", "Route Delay Analysis"),
          div(class = "chart-subtitle", "Top 10 routes by delay rate"),
          ggiraph::girafeOutput(ns("route_delay_chart"), height = "400px")
        )
      ),
      div(class = "column",
        div(class = "chart-container",
          div(class = "chart-title", "Delays by Time Period"),
          div(class = "chart-subtitle", "When do delays occur?"),
          ggiraph::girafeOutput(ns("time_period_chart"), height = "400px")
        )
      )
    ),
    
    # Charts row 2
    div(class = "ui two column stackable grid",
      div(class = "column",
        div(class = "chart-container",
          div(class = "chart-title", "Delay Reasons"),
          div(class = "chart-subtitle", "Top 8 causes of delays"),
          ggiraph::girafeOutput(ns("delay_reasons_chart"), height = "400px")
        )
      ),
      div(class = "column",
        div(class = "chart-container",
          div(class = "chart-title", "Delay Severity Distribution"),
          div(class = "chart-subtitle", "Journey outcomes by delay magnitude"),
          ggiraph::girafeOutput(ns("severity_chart"), height = "400px")
        )
      )
    ),
    
    # Table
    div(class = "chart-container",
      div(class = "chart-title", "Route Performance Details"),
      div(class = "chart-subtitle", "Comprehensive metrics for all routes"),
      reactable::reactableOutput(ns("route_table"))
    )
  )
}

mod_operations_server <- function(id, data) {
  moduleServer(id, function(input, output, session) {
    
    filtered_data <- reactive({
      df <- data()
      if(input$time_filter != "All Periods") {
        df <- df %>% filter(time_period == input$time_filter)
      }
      df
    })
    
    ops_metrics <- reactive({
      df <- filtered_data()
      top_reason <- df %>% filter(!is.na(reason_for_delay)) %>% count(reason_for_delay, sort = TRUE) %>% slice(1)
      list(
        delay_rate = mean(df$is_delayed, na.rm = TRUE) * 100,
        delayed_count = sum(df$is_delayed, na.rm = TRUE),
        avg_delay = mean(df$delay_minutes[df$is_delayed], na.rm = TRUE),
        top_delay_reason = if(nrow(top_reason) > 0) top_reason$reason_for_delay[1] else "N/A",
        top_delay_pct = if(nrow(top_reason) > 0) top_reason$n[1] / sum(df$is_delayed, na.rm = TRUE) * 100 else 0
      )
    })
    
    output$delay_rate <- renderText(paste0(round(ops_metrics()$delay_rate, 1), "%"))
    output$delayed_journeys <- renderText(paste(format(ops_metrics()$delayed_count, big.mark = ","), "delayed"))
    output$avg_delay <- renderText(paste0(round(ops_metrics()$avg_delay, 1), " min"))
    output$top_delay_reason <- renderText({
      reason <- ops_metrics()$top_delay_reason
      if(nchar(reason) > 15) paste0(substr(reason, 1, 12), "...") else reason
    })
    output$top_delay_pct <- renderText(paste0(round(ops_metrics()$top_delay_pct, 1), "% of delays"))
    
    output$route_delay_chart <- ggiraph::renderGirafe({
      df <- filtered_data()
      route_delays <- df %>% group_by(route) %>%
        summarise(total = n(), delayed = sum(is_delayed, na.rm = TRUE), delay_rate = (delayed / total) * 100, .groups = "drop") %>%
        filter(total >= 10) %>% arrange(desc(delay_rate)) %>% head(10) %>%
        mutate(route = forcats::fct_reorder(route, delay_rate))
      
      p <- ggplot(route_delays, aes(x = delay_rate, y = route)) +
        geom_col_interactive(aes(tooltip = glue::glue("{route}\nDelay Rate: {round(delay_rate, 1)}%"), data_id = route),
          fill = "#003f5c", width = 0.7) +
        scale_x_continuous(labels = function(x) paste0(x, "%"), expand = expansion(mult = c(0, 0.1))) +
        labs(x = "Delay Rate", y = NULL) + theme_minimal(base_size = 13) +
        theme(panel.grid.major.y = element_blank(), panel.grid.minor = element_blank())
      ggiraph::girafe(ggobj = p, width_svg = 6, height_svg = 5,
        options = list(ggiraph::opts_hover(css = "fill:#bc5090;cursor:pointer;"), ggiraph::opts_sizing(rescale = TRUE)))
    })
    
    output$time_period_chart <- ggiraph::renderGirafe({
      df <- data()  # Use ALL data to show overall pattern, not filtered
      period_delays <- df %>% filter(!is.na(time_period)) %>% group_by(time_period) %>%
        summarise(total = n(), delayed = sum(is_delayed, na.rm = TRUE), delay_rate = (delayed / total) * 100, .groups = "drop") %>%
        mutate(time_period = factor(time_period, levels = c("Morning Peak", "Off-Peak Day", "Evening Peak", "Off-Peak Evening", "Night"))) %>%
        arrange(time_period) %>%
        mutate(time_period = forcats::fct_reorder(time_period, delay_rate))
      
      p <- ggplot(period_delays, aes(x = delay_rate, y = time_period)) +
        geom_col_interactive(aes(tooltip = glue::glue("{time_period}\nDelay Rate: {round(delay_rate, 1)}%\n{delayed}/{total} journeys"), data_id = time_period),
          fill = "#003f5c", width = 0.7) +
        scale_x_continuous(labels = function(x) paste0(x, "%"), expand = expansion(mult = c(0, 0.1))) +
        labs(x = "Delay Rate", y = NULL) + theme_minimal(base_size = 13) +
        theme(panel.grid.major.y = element_blank(), panel.grid.minor = element_blank())
      ggiraph::girafe(ggobj = p, width_svg = 6, height_svg = 5,
        options = list(ggiraph::opts_hover(css = "fill:#bc5090;cursor:pointer;"), ggiraph::opts_sizing(rescale = TRUE)))
    })
    
    output$delay_reasons_chart <- ggiraph::renderGirafe({
      df <- filtered_data()
      reasons <- df %>% filter(is_delayed, !is.na(reason_for_delay)) %>% count(reason_for_delay, sort = TRUE) %>% head(8) %>%
        mutate(reason_for_delay = forcats::fct_reorder(reason_for_delay, n))
      
      p <- ggplot(reasons, aes(x = n, y = reason_for_delay)) +
        geom_col_interactive(aes(tooltip = glue::glue("{reason_for_delay}\n{format(n, big.mark = ',')} delays"), data_id = reason_for_delay),
          fill = "#003f5c", width = 0.7) +
        scale_x_continuous(labels = scales::comma, expand = expansion(mult = c(0, 0.1))) +
        labs(x = "Number of Delays", y = NULL) + theme_minimal(base_size = 13) +
        theme(panel.grid.major.y = element_blank(), panel.grid.minor = element_blank())
      ggiraph::girafe(ggobj = p, width_svg = 6, height_svg = 5,
        options = list(ggiraph::opts_hover(css = "fill:#bc5090;cursor:pointer;"), ggiraph::opts_sizing(rescale = TRUE)))
    })
    
    output$severity_chart <- ggiraph::renderGirafe({
      df <- filtered_data()
      severity <- df %>% filter(!is.na(delay_severity)) %>% count(delay_severity) %>%
        mutate(delay_severity = factor(delay_severity, levels = c("On Time/Early", "Minor Delay (1-5 min)", 
          "Moderate Delay (6-15 min)", "Significant Delay (16-30 min)", "Major Delay (30+ min)", "Unknown")))
      
      p <- ggplot(severity, aes(x = n, y = delay_severity)) +
        geom_col_interactive(aes(tooltip = glue::glue("{delay_severity}\n{format(n, big.mark = ',')} journeys"), data_id = delay_severity),
          fill = "#003f5c", width = 0.7) +
        scale_x_continuous(labels = scales::comma, expand = expansion(mult = c(0, 0.1))) +
        labs(x = "Number of Journeys", y = NULL) + theme_minimal(base_size = 13) +
        theme(panel.grid.major.y = element_blank(), panel.grid.minor = element_blank())
      ggiraph::girafe(ggobj = p, width_svg = 6, height_svg = 5,
        options = list(ggiraph::opts_hover(css = "fill:#bc5090;cursor:pointer;"), ggiraph::opts_sizing(rescale = TRUE)))
    })
    
    output$route_table <- reactable::renderReactable({
      df <- filtered_data()
      route_metrics <- df %>% group_by(route) %>%
        summarise(journeys = n(), delayed = sum(is_delayed, na.rm = TRUE), delay_rate = (delayed / journeys) * 100,
          avg_delay = mean(delay_minutes[is_delayed], na.rm = TRUE), .groups = "drop") %>% arrange(desc(delay_rate))
      
      reactable::reactable(route_metrics,
        columns = list(
          route = reactable::colDef(name = "Route", minWidth = 200),
          journeys = reactable::colDef(name = "Journeys", format = reactable::colFormat(separators = TRUE), align = "right"),
          delayed = reactable::colDef(name = "Delayed", format = reactable::colFormat(separators = TRUE), align = "right"),
          delay_rate = reactable::colDef(name = "Delay Rate", format = reactable::colFormat(suffix = "%", digits = 1), align = "right",
            style = function(value) {
              color <- if (value >= 20) "#e74c3c" else if (value >= 10) "#f39c12" else "#2ecc71"
              list(color = color, fontWeight = 600)
            }),
          avg_delay = reactable::colDef(name = "Avg Delay (min)", format = reactable::colFormat(digits = 1), align = "right")
        ),
        searchable = TRUE, defaultPageSize = 10, striped = TRUE, highlight = TRUE
      )
    })
  })
}
