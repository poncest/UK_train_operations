## app.R - UK Train Operations Dashboard

library(shiny)
library(shiny.semantic)
library(dplyr)
library(tidyr)
library(ggplot2)
library(ggiraph)
library(reactable)
library(scales)
library(glue)
library(forcats)

trains_clean <- readRDS("data/processed/trains_clean.rds")
source("R/mod_executive.R", local = FALSE)
source("R/mod_operations.R", local = FALSE)
source("R/mod_revenue.R", local = FALSE)

ui <- semanticPage(
  
  tags$head(
    tags$script(HTML("
      $(document).ready(function() {
        // ABOUT: make the header icon reliably clickable (and prevent anchor default).
        $(document).on('click', '#about_btn', function(e) {
          e.preventDefault();
          Shiny.setInputValue('show_about', Date.now(), {priority: 'event'});
        });

        // SEMANTIC UI: initialize / refresh accordions whenever Shiny updates the DOM.
        var initAccordions = function() {
          try {
            $('.ui.accordion').accordion('refresh');
            $('.ui.accordion').accordion();
          } catch (err) {}
        };
        initAccordions();
        $(document).on('shiny:value shiny:recalculated shiny:message', initAccordions);
      });
    ")),
    tags$style(HTML("
      body { background: #f5f7fa; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif; }
      .ui.inverted.menu { background: linear-gradient(135deg, #003f5c 0%, #2f4b7c 50%, #58508d 100%); border: none; box-shadow: 0 2px 12px rgba(0,0,0,0.15); margin-bottom: 0 !important; }
      .ui.inverted.menu .item { font-weight: 500; transition: all 0.2s; cursor: pointer; }
      .ui.inverted.menu .item:hover { background: rgba(255,255,255,0.1) !important; }
      .ui.inverted.menu .active.item { background: rgba(255,255,255,0.15) !important; border-bottom: 3px solid #bc5090 !important; }
      .stat-card { background: white; padding: 28px; border-radius: 12px; box-shadow: 0 1px 3px rgba(0,0,0,0.08); margin-bottom: 24px; transition: transform 0.2s, box-shadow 0.2s; border-left: 4px solid transparent; }
      .stat-card:hover { transform: translateY(-4px); box-shadow: 0 8px 16px rgba(0,0,0,0.12); }
      .stat-card.primary { border-left-color: #003f5c; }
      .stat-card.success { border-left-color: #2ecc71; }
      .stat-card.warning { border-left-color: #f39c12; }
      .stat-card.danger { border-left-color: #e74c3c; }
      .stat-label { font-size: 12px; color: #718096; font-weight: 600; text-transform: uppercase; letter-spacing: 0.8px; margin-bottom: 12px; display: flex; align-items: center; gap: 8px; }
      .stat-value { font-size: 38px; font-weight: 700; line-height: 1.2; margin-bottom: 8px; }
      .stat-subtitle { font-size: 13px; color: #718096; font-weight: 500; }
      .info-icon { color: #a0aec0; cursor: help; font-size: 14px; }
      .info-icon:hover { color: #003f5c; }
      .chart-container { background: white; padding: 28px; border-radius: 12px; box-shadow: 0 1px 3px rgba(0,0,0,0.08); margin-bottom: 24px; }
      .chart-title { font-size: 18px; font-weight: 600; color: #2d3748; margin-bottom: 8px; }
      .chart-subtitle { font-size: 13px; color: #718096; margin-bottom: 20px; }
      .page-title { font-size: 32px; font-weight: 700; color: #1a202c; margin-bottom: 8px; }
      .page-subtitle { font-size: 16px; color: #718096; }
      .app-footer { margin-top: 48px; padding: 24px 0; text-align: center; color: #a0aec0; font-size: 13px; border-top: 1px solid #e2e8f0; }
    "))
  ),
  
  div(class = "ui fixed inverted menu",
    div(class = "ui container",
      a(class = "header item", style = "font-size: 18px; font-weight: 600;",
        icon("train"), "UK Train Operations"),
      
      a(class = "item active", id = "nav_executive",
        onclick = "Shiny.setInputValue('current_tab', 'executive', {priority: 'event'}); $('.ui.menu .item').removeClass('active'); $('#nav_executive').addClass('active');",
        icon("chart line"), "Executive"),
      a(class = "item", id = "nav_operations", 
        onclick = "Shiny.setInputValue('current_tab', 'operations', {priority: 'event'}); $('.ui.menu .item').removeClass('active'); $('#nav_operations').addClass('active');",
        icon("cogs"), "Operations"),
      a(class = "item", id = "nav_revenue",
        onclick = "Shiny.setInputValue('current_tab', 'revenue', {priority: 'event'}); $('.ui.menu .item').removeClass('active'); $('#nav_revenue').addClass('active');",
        icon("money bill alternate"), "Revenue"),
      
      div(class = "right menu",
        a(
          class = "item",
          id = "about_btn",
          href = "#",
          onclick = "Shiny.setInputValue('show_about', Date.now(), {priority: 'event'}); return false;",
          icon("info circle"), " About"
        )
      )
    )
  ),
  
  div(class = "ui container", style = "margin-top: 80px; margin-bottom: 40px;",
    div(id = "tab_content",
      conditionalPanel(condition = "input.current_tab == 'executive' || typeof input.current_tab == 'undefined'",
        mod_executive_ui("executive")),
      conditionalPanel(condition = "input.current_tab == 'operations'",
        mod_operations_ui("operations")),
      conditionalPanel(condition = "input.current_tab == 'revenue'",
        mod_revenue_ui("revenue"))
    )
  ),
  
  div(class = "app-footer",
    div(class = "ui container",
      div(style = "margin-bottom: 16px;",
        "UK Train Operations Dashboard | Built with Appsilon Stack | Data: Jan-Apr 2024"
      ),
      div(style = "margin-bottom: 16px;",
        "© 2025 Steven Ponce | All Rights Reserved | v1.0 · Dec 2025"
      ),
      div(
        a(href = "https://github.com/poncest", target = "_blank", style = "color: #a0aec0; margin: 0 12px;",
          icon("github"), " GitHub"),
        a(href = "https://www.linkedin.com/in/stevenponce/", target = "_blank", style = "color: #a0aec0; margin: 0 12px;",
          icon("linkedin"), " LinkedIn"),
        a(href = "https://x.com/sponce1", target = "_blank", style = "color: #a0aec0; margin: 0 12px;",
          tags$i(class = "fab fa-x-twitter"), " X")
      )
    )
  )
)

server <- function(input, output, session) {
  
  trains_data <- reactive({ trains_clean })
  
  mod_executive_server("executive", data = trains_data)
  mod_operations_server("operations", data = trains_data)
  mod_revenue_server("revenue", data = trains_data)
  
  observeEvent(input$show_about, {
    
    create_modal(
      modal(
        id = "about-modal",
        title = "About UK Train Operations",
        close_icon = TRUE,
        content = list(
          div(
            style = "padding: 6px 0;",
            
            h4("Purpose"),
            p("Executive-style monitoring of rail performance and revenue patterns, designed for Operations and Revenue stakeholders."),
            
            h4("Data"),
            tags$ul(
              tags$li("Synthetic UK Train Operations dataset (Jan–Apr 2024)"),
              tags$li("Dataset created for portfolio and demonstration purposes, inspired by real-world rail operations scenarios"),
              tags$li("Metrics are illustrative and do not represent real operator performance")
            ),
            
            h4("How to use"),
            tags$ul(
              tags$li(tags$b("Executive:"), " Scan KPIs and high-level trends to spot changes quickly."),
              tags$li(tags$b("Operations:"), " Diagnose delay drivers and prioritize high-impact routes."),
              tags$li(tags$b("Revenue:"), " Review booking behavior and route-level revenue concentration.")
            ),
            
            h4("Disclaimer"),
            tags$ul(
              tags$li("Portfolio project using synthetic data."),
              tags$li("Not affiliated with National Rail, any UK rail operator, or transportation authority.")
            ),
            
            div(
              style = "margin-top: 14px;",
              a(
                href = "https://stevenponce.netlify.app/",
                target = "_blank",
                class = "ui button",
                icon("briefcase"), " Portfolio"
              ),
              a(
                href = "https://github.com/poncest",
                target = "_blank",
                class = "ui button",
                icon("github"), " GitHub"
              ),
              a(
                href = "https://www.linkedin.com/in/stevenponce/",
                target = "_blank",
                class = "ui button",
                icon("linkedin"), " LinkedIn"
              )
            )
          )
        )
      )
    )
  })
}

shinyApp(ui = ui, server = server)
