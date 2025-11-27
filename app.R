# app.R - Overdose Risk Assessment Tool
# Deployed on Hugging Face Spaces

library(shiny)
library(caret)
library(ranger)

# Load models at startup
rf_od  <- readRDS("models/RF_OD_slim.rds")
rf_fod <- readRDS("models/RF_FOD_slim.rds")

# Force garbage collection
gc()

# ---- Feature definitions ----
medical <- c("ost", "diabetes_date_b", "hypertension_date_b", "asthma_date_b", 
             "copd_date_b", "ckd_date_b", "depression_date_b", "epilepsy_date_b")

cardio <- c("heart_failure_date_b", "ihd_date_b", "angina_date_b", "ami_date_b",
            "isch_stroke_date_b", "haemorr_stroke_date_b", "hosp_stroke_date_b", 
            "hosp_tia_date_b")

neuro <- c("alzheimer_dementia_date_b", "parkinsonism_date_b", "ms_date_b")

musculo <- c("rheumatoid_arthritis_date_b", "osteo_arthritis_date_b", 
             "osteo_porosis_date_b")

mental <- c("mood_anx_date_b", "Mooddisorders", "psychoticdisorders", 
            "Personalitydisorders", "Neuroticrelateddisorders", 
            "Neurocognitivedisorders", "Intellectualdisability",
            "Developmentdisorders", "earlyonsetdisorders", 
            "Multiplementalillness", "Behaviouralpsychologicaldisturbances")

substance <- c("Opioiduse", "Alcoholuse", "Tobaccouse", "Cannabinoiduse", 
               "Cocaineuse", "Stimulantuse", "Sedativeandhypnoticuse", 
               "Hallucinogensuse", "Polysubstance", "Otherpsychoactivedruguse")

infect <- c("Endocarditis", "Osteomyelitis", "Tissueinfection", "Sepsis")

all_features <- c(medical, cardio, neuro, musculo, mental, substance, infect)

# Human-readable labels
nice_label <- function(var) {
  labels <- c(
    ost = "Opioid Substitution Therapy",
    diabetes_date_b = "Diabetes",
    hypertension_date_b = "Hypertension",
    asthma_date_b = "Asthma",
    copd_date_b = "COPD",
    ckd_date_b = "Chronic Kidney Disease",
    depression_date_b = "Depression",
    epilepsy_date_b = "Epilepsy",
    heart_failure_date_b = "Heart Failure",
    ihd_date_b = "Ischemic Heart Disease",
    angina_date_b = "Angina",
    ami_date_b = "Acute MI",
    isch_stroke_date_b = "Ischemic Stroke",
    haemorr_stroke_date_b = "Hemorrhagic Stroke",
    hosp_stroke_date_b = "Hospitalized Stroke",
    hosp_tia_date_b = "TIA",
    alzheimer_dementia_date_b = "Dementia",
    parkinsonism_date_b = "Parkinsonism",
    ms_date_b = "Multiple Sclerosis",
    rheumatoid_arthritis_date_b = "Rheumatoid Arthritis",
    osteo_arthritis_date_b = "Osteoarthritis",
    osteo_porosis_date_b = "Osteoporosis",
    mood_anx_date_b = "Mood/Anxiety Disorder",
    Mooddisorders = "Mood Disorders",
    psychoticdisorders = "Psychotic Disorders",
    Personalitydisorders = "Personality Disorders",
    Neuroticrelateddisorders = "Neurotic Disorders",
    Neurocognitivedisorders = "Neurocognitive Disorders",
    Intellectualdisability = "Intellectual Disability",
    Developmentdisorders = "Developmental Disorders",
    earlyonsetdisorders = "Early Onset Disorders",
    Multiplementalillness = "Multiple Mental Illness",
    Behaviouralpsychologicaldisturbances = "Behavioral Disturbances",
    Opioiduse = "Opioid Use",
    Alcoholuse = "Alcohol Use",
    Tobaccouse = "Tobacco Use",
    Cannabinoiduse = "Cannabis Use",
    Cocaineuse = "Cocaine Use",
    Stimulantuse = "Stimulant Use",
    Sedativeandhypnoticuse = "Sedative/Hypnotic Use",
    Hallucinogensuse = "Hallucinogen Use",
    Polysubstance = "Polysubstance Use",
    Otherpsychoactivedruguse = "Other Psychoactive Drug Use",
    Endocarditis = "Endocarditis",
    Osteomyelitis = "Osteomyelitis",
    Tissueinfection = "Tissue Infection",
    Sepsis = "Sepsis"
  )
  if (var %in% names(labels)) labels[[var]] else var
}

# Null coalescing operator
`%||%` <- function(a, b) if (is.null(a)) b else a

# ---- UI ----
ui <- fluidPage(
  tags$head(
    tags$style(HTML("
      body { background: #f5f5f5; font-family: 'Segoe UI', Arial, sans-serif; }
      .container-fluid { max-width: 900px; margin: auto; padding: 20px; }
      .header { background: linear-gradient(135deg, #1565c0, #42a5f5); 
                color: white; padding: 24px; border-radius: 12px; margin-bottom: 24px; }
      .header h2 { margin: 0 0 8px 0; }
      .header p { margin: 0; opacity: 0.9; }
      .section { background: white; padding: 20px; margin-bottom: 16px; 
                 border-radius: 10px; box-shadow: 0 2px 8px rgba(0,0,0,0.08); }
      .section h4 { color: #1565c0; margin-top: 0; border-bottom: 2px solid #e3f2fd; 
                    padding-bottom: 12px; margin-bottom: 16px; }
      .btn-predict { background: #1565c0; color: white; font-size: 18px; 
                     padding: 14px 40px; border: none; border-radius: 8px; 
                     cursor: pointer; transition: background 0.2s; }
      .btn-predict:hover { background: #0d47a1; color: white; }
      .result-high { background: #ffebee; border-left: 5px solid #c62828; 
                     padding: 20px; border-radius: 8px; margin-top: 24px; }
      .result-low { background: #e8f5e9; border-left: 5px solid #2e7d32; 
                    padding: 20px; border-radius: 8px; margin-top: 24px; }
      .result-high h3 { color: #c62828; margin-top: 0; }
      .result-low h3 { color: #2e7d32; margin-top: 0; }
      .radio-inline { margin-right: 20px; }
      .disclaimer { background: #fff3e0; border-left: 4px solid #ff9800; 
                    padding: 16px; border-radius: 6px; margin-top: 24px; }
    "))
  ),
  
  div(class = "header",
      h2("Overdose Risk Assessment Tool"),
      p("Machine Learning Models for Clinical Risk Prediction"),
      p(style = "font-size: 12px; margin-top: 8px; opacity: 0.8;", 
        "Research demonstration by Andy Tai, University of British Columbia")
  ),
  
  # Model selection
  div(class = "section",
      h4("Select Assessment Type"),
      radioButtons("model_type", NULL,
                   choices = c("General Overdose Risk (RF_OD)" = "od",
                               "Fatal Overdose Risk (RF_FOD)" = "fod"),
                   selected = "od", inline = TRUE)
  ),
  
  # FOD-specific input
  conditionalPanel(
    condition = "input.model_type == 'fod'",
    div(class = "section",
        h4("Overdose History"),
        numericInput("total_od_n", "Total Previous Overdoses", value = 0, min = 0, step = 1)
    )
  ),
  
  # Substance-related disorders
  div(class = "section",
      h4("Substance-Related Disorders"),
      radioButtons("substancerelated_disorders", "Substance-Related Disorders (General)",
                   choices = c("No" = 0, "Yes" = 1), inline = TRUE)
  ),
  
  # Medical conditions
  div(class = "section",
      h4("Medical Conditions"),
      fluidRow(
        lapply(medical, function(v) {
          column(4, radioButtons(v, nice_label(v), choices = c("No" = 0, "Yes" = 1), inline = TRUE))
        })
      )
  ),
  
  # Cardiovascular
  div(class = "section",
      h4("Cardiovascular Conditions"),
      fluidRow(
        lapply(cardio, function(v) {
          column(4, radioButtons(v, nice_label(v), choices = c("No" = 0, "Yes" = 1), inline = TRUE))
        })
      )
  ),
  
  # Neurological
  div(class = "section",
      h4("Neurological Conditions"),
      fluidRow(
        lapply(neuro, function(v) {
          column(4, radioButtons(v, nice_label(v), choices = c("No" = 0, "Yes" = 1), inline = TRUE))
        })
      )
  ),
  
  # Musculoskeletal
  div(class = "section",
      h4("Musculoskeletal Conditions"),
      fluidRow(
        lapply(musculo, function(v) {
          column(4, radioButtons(v, nice_label(v), choices = c("No" = 0, "Yes" = 1), inline = TRUE))
        })
      )
  ),
  
  # Mental Health
  div(class = "section",
      h4("Mental Health Conditions"),
      fluidRow(
        lapply(mental, function(v) {
          column(4, radioButtons(v, nice_label(v), choices = c("No" = 0, "Yes" = 1), inline = TRUE))
        })
      )
  ),
  
  # Substance Use
  div(class = "section",
      h4("Substance Use History"),
      fluidRow(
        lapply(substance, function(v) {
          column(4, radioButtons(v, nice_label(v), choices = c("No" = 0, "Yes" = 1), inline = TRUE))
        })
      )
  ),
  
  # Infections
  div(class = "section",
      h4("Infectious Complications"),
      fluidRow(
        lapply(infect, function(v) {
          column(3, radioButtons(v, nice_label(v), choices = c("No" = 0, "Yes" = 1), inline = TRUE))
        })
      )
  ),
  
  # Calculate button
  div(style = "text-align: center; margin: 30px 0;",
      actionButton("calculate", "Calculate Risk", class = "btn-predict")
  ),
  
  # Results
  uiOutput("results"),
  
  # Disclaimer
  div(class = "disclaimer",
      h4(style = "margin-top: 0; color: #e65100;", "Important Disclaimer"),
      p("This tool is for research demonstration purposes only. It is not intended for clinical decision-making or patient care."),
      p("Models trained on British Columbia healthcare data (2015-2019).")
  )
)

# ---- Server ----
server <- function(input, output, session) {
  
  # Build prediction data frame
  build_newdata <- reactive({
    vals <- lapply(all_features, function(nm) as.numeric(input[[nm]] %||% 0))
    names(vals) <- all_features
    
    sr_val <- as.numeric(input$substancerelated_disorders %||% 0)
    
    if (input$model_type == "od") {
      vals[["substancerelated.disorders"]] <- sr_val
    } else {
      vals[["substancerelateddisorders.x"]] <- sr_val
      vals[["total_od_n"]] <- as.numeric(input$total_od_n %||% 0)
    }
    
    as.data.frame(vals, check.names = FALSE)
  })
  
  # Run prediction
  result <- eventReactive(input$calculate, {
    model <- if (input$model_type == "od") rf_od else rf_fod
    nd <- build_newdata()
    
    if (!is.null(model$preProcess)) {
      nd <- predict(model$preProcess, nd)
    }
    
    pred_prob  <- predict(model, newdata = nd, type = "prob")
    pred_class <- predict(model, newdata = nd, type = "raw")
    
    list(
      prediction = as.character(pred_class[1]),
      prob_no    = pred_prob[1, "No"],
      prob_yes   = pred_prob[1, "Yes"],
      confidence = max(pred_prob[1, ])
    )
  })
  
  # Render results
  output$results <- renderUI({
    req(result())
    res <- result()
    is_high <- tolower(res$prediction) == "yes"
    
    div(class = if (is_high) "result-high" else "result-low",
        h3(if (is_high) "HIGH RISK" else "LOW RISK"),
        p(strong("Risk Classification: "), res$prediction),
        p(strong("Confidence: "), sprintf("%.1f%%", res$confidence * 100)),
        p(strong("Probability of Overdose (Yes): "), sprintf("%.1f%%", res$prob_yes * 100)),
        p(strong("Probability of No Overdose (No): "), sprintf("%.1f%%", res$prob_no * 100))
    )
  })
}

shinyApp(ui, server)
