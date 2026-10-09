// Approved English catalogue from the 2026-09-18 review PDF.
export const BOT_TEMPLATES: Record<string, {title: string; body: string}> = {
  "W01": {
    "title": "Main welcome message",
    "body": "Assalam-o-Alaikum and welcome to Get Estimates.\n\nWe are happy to help you plan your home with care. I am the AI Assistant, and I can guide you about services, required details, design categories, interior designing, architecture / house maps, and estimate preparation.\n\nPlease choose what you need:\n\n1. Design guidance\n2. Interior designing\n3. Architecture / house maps\n4. Estimate requirements\n5. Talk to Support Team\n\nFor any price, pricing, cost, quote, rate, discount, or budget concern, our Support Team will review your details and confirm the amount"
  },
  "D01": {
    "title": "First reply",
    "body": "Every beautiful space begins with an idea. Let us help you find yours.\n\nVisit our Inspiration Gallery and discover ideas for a home that feels truly yours:\nhttps://getestimates.pk/homeowner/\n\nSave a design you love and share it with us. We will help you explore the style, materials and details for your space.\n\nWhat would you like to design - a main gate, railing / grill, staircase, doors / windows, kitchen / wardrobe, ceiling / pergola, or something else?\n\nSend the category name or a reference photo to get started."
  },
  "D02": {
    "title": "Understand preferences",
    "body": "For your {category}, which style do you prefer: modern, simple, classic, or custom?\n\nIf available, share the approximate size and whether it is for indoor or outdoor use. If you are unsure, tell me and I will explain the options.\n\nVisit our Inspiration Gallery and discover ideas for a home that feels truly yours:\nhttps://getestimates.pk/homeowner/\n\nSave a design you love and share it with us. We will help you explore the style, materials and details for your space."
  },
  "D03": {
    "title": "Guidance response",
    "body": "Design guidance for {category}:\n{relevant_design_guidance}\n\nMaterial options: {suitable_material_options}\nPractical considerations: {maintenance_and_installation_notes}\n\nWould you like more design guidance or to speak with our Support Team?\n\nVisit our Inspiration Gallery and discover ideas for a home that feels truly yours:\nhttps://getestimates.pk/homeowner/\n\nSave a design you love and share it with us. We will help you explore the style, materials and details for your space."
  },
  "D04": {
    "title": "Design consultation summary",
    "body": "Your design brief:\nCategory: {category}\nStyle: {style}\nSize / use: {size_and_usage}\nReference files: {attachment_summary}\n\nSend - Request a Support Team review\nEdit - Update details"
  },
  "I01": {
    "title": "First reply",
    "body": "We would be happy to help with your interior designing requirements.\n\nWhich space are you planning: bedroom, living room, kitchen, office / shop, or a complete home? Please also share your city.\n\nVisit our Inspiration Gallery and discover ideas for a home that feels truly yours:\nhttps://getestimates.pk/homeowner/\n\nSave a design you love and share it with us. We will help you explore the style, materials and details for your space."
  },
  "I02": {
    "title": "Collect the brief",
    "body": "For your {space}, please share the approximate size and the style you like.\n\nYou may attach photos of the existing space or reference designs. If the style is not decided, I can help you compare ideas. You do not need to know every detail to request a consultation.\n\nVisit our Inspiration Gallery and discover ideas for a home that feels truly yours:\nhttps://getestimates.pk/homeowner/\n\nSave a design you love and share it with us. We will help you explore the style, materials and details for your space."
  },
  "I03": {
    "title": "General guidance",
    "body": "For your {space}, here is a suggested direction:\n{layout_style_material_and_lighting_guidance}\n\nWould you like to refine these ideas or request a consultation with our Support Team?\n\nVisit our Inspiration Gallery and discover ideas for a home that feels truly yours:\nhttps://getestimates.pk/homeowner/\n\nSave a design you love and share it with us. We will help you explore the style, materials and details for your space."
  },
  "I04": {
    "title": "Consultation summary",
    "body": "Your interior consultation request:\nSpace: {space}\nCity: {city}\nApproximate size: {size}\nPreferred style: {style}\nReferences: {attachment_summary}\nOther requirements: {requirements}\n\nSend - Request a Support Team consultation\nEdit - Update details"
  },
  "A01": {
    "title": "First reply",
    "body": "What architecture / house map service do you need?\n\n- New floor plan / house map\n- Front elevation\n- Changes to an existing plan\n- Drawing review\n\nPlease share the service, city and plot size. If you know the plot dimensions, include the measurement unit.\n\nVisit our Inspiration Gallery and discover ideas for a home that feels truly yours:\nhttps://getestimates.pk/homeowner/\n\nSave a design you love and share it with us. We will help you explore the style, materials and details for your space."
  },
  "A02": {
    "title": "Requirements",
    "body": "How many floors are you planning, and what are your main requirements?\n\nFor example: bedrooms, bathrooms, parking, drawing room, separate entrance or rental portion.\n\nYou may also attach an existing drawing, PDF, sketch or reference image.\n\nVisit our Inspiration Gallery and discover ideas for a home that feels truly yours:\nhttps://getestimates.pk/homeowner/\n\nSave a design you love and share it with us. We will help you explore the style, materials and details for your space."
  },
  "A03": {
    "title": "Review summary",
    "body": "Your architecture request:\nService: {service}\nCity: {city}\nPlot size and unit: {plot_size}\nFloors: {floors}\nRequirements: {requirements}\nDrawings / references: {attachment_summary}\n\nSend - Request a Support Team review\nEdit - Update details"
  },
  "E01": {
    "title": "First reply",
    "body": "We can help you prepare the details needed for an estimate. Which item or service is your request for, and in which city?\n\nIf you have a BOQ, drawing, photo or requirements list, you may attach it directly.\n\nOur Support Team will review the details and confirm any amount."
  },
  "E02": {
    "title": "Collect available details",
    "body": "For {category}, please share any details you already have:\n\n- Dimensions and measurement unit\n- Quantity\n- Material / finish preference\n- Supply only or installation required\n\nIf these are not decided, reply \"Need guidance\". Missing optional details will not prevent a Support Team request."
  },
  "E03": {
    "title": "Estimate request summary",
    "body": "Your estimate request:\nCategory: {category}\nCity: {city}\nDimensions and unit: {dimensions}\nQuantity: {quantity}\nMaterial / finish: {material_finish}\nInstallation: {installation}\nAttachments: {attachment_summary}\n\nThe Support Team will review your requirements and confirm the amount.\n\nSend - Submit the request\nEdit - Update details"
  },
  "E04": {
    "title": "Price or budget raised at any step",
    "body": "Our Support Team will review your details and confirm the amount. I am processing your request with the information you have already shared. You can add any remaining details in this chat."
  },
  "S01": {
    "title": "Handoff processing",
    "body": "Your Support Team request is being processed. I am including the conversation and the details you have already shared."
  },
  "S02": {
    "title": "Saved and successfully assigned",
    "body": "Your request has been assigned to our Support Team.\n\nReference: {ticket_id}\n\nThe team will continue with you in this chat. You may send any additional details or photos here."
  },
  "S03": {
    "title": "Saved, assignment pending",
    "body": "Your request has been received and is in the Support Team queue.\n\nReference: {ticket_id}\n\nAn agent has not been assigned yet. You may add more details in this chat."
  },
  "S04": {
    "title": "Request could not be submitted",
    "body": "We are sorry, a technical issue prevented your request from being submitted to the Support Team.\n\nPlease reply Retry to try again."
  },
  "S05": {
    "title": "Existing open request",
    "body": "You already have an open Support Team request: {ticket_id}. I am adding your message to that conversation so the team can continue from the existing details."
  },
  "C01": {
    "title": "Unrecognized option",
    "body": "I could not identify your selection. Please send a number from 1 to 5 or describe what you need. Reply Menu to see the main options."
  },
  "C02": {
    "title": "Greeting during an active request",
    "body": "Assalam-o-Alaikum! Let us continue your {service} request.\n\n{next_unanswered_question}"
  },
  "C03": {
    "title": "Attachment received / needs context",
    "body": "Your file has been received. Which item or service is it for?"
  },
  "C04": {
    "title": "File or voice content cannot be read",
    "body": "Your attachment has been received, but I could not read or transcribe its contents. Please send a short text description, or reply 5 to speak with our Support Team."
  },
  "C05": {
    "title": "Urgency acknowledgement",
    "body": "I have marked your request as urgent for the Support Team to review. The team will confirm availability; an immediate response is not yet confirmed."
  },
  "C06": {
    "title": "Resolution check",
    "body": "Has your issue been resolved?\n\nSolved - Complete this request\nNot solved - Ask the Support Team to review it again"
  },
  "C07": {
    "title": "Rating after confirmed resolution",
    "body": "Thank you. Please rate your support experience from 1 to 5, where 1 is the lowest and 5 is the highest. You may also leave a comment."
  }
};
