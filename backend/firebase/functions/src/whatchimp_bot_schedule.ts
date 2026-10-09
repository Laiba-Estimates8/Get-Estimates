import {onSchedule} from "firebase-functions/v2/scheduler";
import {maintainBotOperations} from "./whatchimp_bot_maintenance";

export const reconcileWhatChimpBotOperations=onSchedule({schedule:"every 15 minutes",timeZone:"Asia/Karachi",maxInstances:1},async()=>{
  await maintainBotOperations();
});
