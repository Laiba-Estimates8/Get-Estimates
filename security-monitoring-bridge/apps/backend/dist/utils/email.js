"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.sendAlertEmail = sendAlertEmail;
const nodemailer_1 = __importDefault(require("nodemailer"));
const logger_1 = require("./logger");
const transporter = nodemailer_1.default.createTransport({
    host: process.env.SMTP_HOST || 'smtp.gmail.com',
    port: parseInt(process.env.SMTP_PORT || '587'),
    secure: false,
    auth: {
        user: process.env.GMAIL_USER,
        pass: process.env.GMAIL_APP_PASSWORD,
    },
});
async function sendAlertEmail(options) {
    try {
        const htmlContent = generateAlertHTML(options);
        const mailOptions = {
            from: process.env.GMAIL_USER,
            to: 'safi.operationskhirki@gmail.com',
            subject: options.subject,
            html: htmlContent,
        };
        await transporter.sendMail(mailOptions);
        (0, logger_1.logInfo)('Alert email sent', {
            subject: options.subject,
            errorType: options.errorType,
        });
        return true;
    }
    catch (error) {
        (0, logger_1.logError)('Failed to send alert email', { error, options });
        return false;
    }
}
function generateAlertHTML(options) {
    const { subject, errorType, appVersion, userId, timestamp, errorCount, criticalCount, message, } = options;
    return `
    <!DOCTYPE html>
    <html>
    <head>
      <style>
        body { font-family: Arial, sans-serif; color: #333; }
        .container { max-width: 600px; margin: 0 auto; padding: 20px; }
        .header { background-color: #f44336; color: white; padding: 20px; border-radius: 5px; }
        .content { background-color: #f5f5f5; padding: 20px; margin-top: 20px; border-radius: 5px; }
        .footer { margin-top: 20px; font-size: 12px; color: #999; }
        .detail { margin-bottom: 10px; }
        .label { font-weight: bold; }
      </style>
    </head>
    <body>
      <div class="container">
        <div class="header">
          <h2>${subject}</h2>
        </div>

        <div class="content">
          ${message ? `<p>${message}</p>` : ''}

          <div class="detail">
            <span class="label">Error Type:</span> ${errorType || 'N/A'}
          </div>

          ${appVersion ? `
            <div class="detail">
              <span class="label">App Version:</span> ${appVersion}
            </div>
          ` : ''}

          ${userId ? `
            <div class="detail">
              <span class="label">User ID:</span> ${userId}
            </div>
          ` : ''}

          ${timestamp ? `
            <div class="detail">
              <span class="label">Timestamp:</span> ${new Date(timestamp).toLocaleString()}
            </div>
          ` : ''}

          ${errorCount ? `
            <div class="detail">
              <span class="label">Error Count:</span> ${errorCount}
            </div>
          ` : ''}

          ${criticalCount ? `
            <div class="detail">
              <span class="label">Critical Errors:</span> ${criticalCount}
            </div>
          ` : ''}
        </div>

        <div class="footer">
          <p>This is an automated alert from Get Estimates Error Monitoring System.</p>
          <p>Do not reply to this email.</p>
        </div>
      </div>
    </body>
    </html>
  `;
}
//# sourceMappingURL=email.js.map