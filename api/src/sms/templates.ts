import { formatBsShort, toNepaliDigits, weekdayNe } from '../lib/bs.js';

type Lang = 'en' | 'ne';

export const otpSms = (code: string, lang: Lang) =>
  lang === 'ne'
    ? `खोप: तपाईंको प्रमाणीकरण कोड ${toNepaliDigits(code)} हो। ५ मिनेटमा समाप्त हुन्छ। कसैलाई नदिनुहोस्।`
    : `Khop: your verification code is ${code}. It expires in 5 minutes. Do not share it.`;

/** Reminder sent before / on the due date. */
export function reminderSms(o: {
  lang: Lang; childName: string; vaccines: string[]; dueDate: Date; healthPost?: string | null; daysLeft: number;
}) {
  o = { ...o, childName: o.childName.split(' ')[0] };
  const when = formatBsShort(o.dueDate, o.lang);
  if (o.lang === 'ne') {
    const rel = o.daysLeft <= 0 ? 'आज' : `${toNepaliDigits(o.daysLeft)} दिनमा (${when})`;
    return `खोप: ${o.childName}को ${o.vaccines.join(', ')} खोप ${rel} छ।${o.healthPost ? ` ${o.healthPost}मा आउनुहोस्।` : ''} खोप निःशुल्क छ।`;
  }
  const rel = o.daysLeft <= 0 ? 'today' : `in ${o.daysLeft} day${o.daysLeft === 1 ? '' : 's'} (${when})`;
  return `Khop: ${o.childName}'s ${o.vaccines.join(', ')} vaccine${o.vaccines.length > 1 ? 's are' : ' is'} due ${rel}.${o.healthPost ? ` Visit ${o.healthPost}.` : ''} Vaccines are free.`;
}

export function overdueSms(o: { lang: Lang; childName: string; vaccines: string[]; daysLate: number; healthPost?: string | null }) {
  o = { ...o, childName: o.childName.split(' ')[0] };
  if (o.lang === 'ne') {
    return `खोप: ${o.childName}को ${o.vaccines.join(', ')} खोप ${toNepaliDigits(o.daysLate)} दिन ढिला भइसक्यो।${o.healthPost ? ` कृपया छिट्टै ${o.healthPost}मा आउनुहोस्।` : ' कृपया छिट्टै स्वास्थ्य चौकी जानुहोस्।'}`;
  }
  return `Khop: ${o.childName}'s ${o.vaccines.join(', ')} vaccine is ${o.daysLate} days late.${o.healthPost ? ` Please visit ${o.healthPost} soon.` : ' Please visit your health post soon.'}`;
}

/** H7 contact-parent template (Nepali first: FCHVs prefer Nepali). */
export function contactParentSms(o: { lang: Lang; guardianName?: string | null; childName: string; vaccines: string[]; healthPost: string; sessionText?: string }) {
  if (o.lang === 'ne') {
    return `नमस्ते${o.guardianName ? ` ${o.guardianName}` : ''}, ${o.childName}को ${o.vaccines.join(', ')} खोप लगाउन बाँकी छ। ${o.sessionText ?? 'कृपया'} ${o.healthPost}मा आउनुहोस्। खोप निःशुल्क छ। - खोप`;
  }
  return `Hello${o.guardianName ? ` ${o.guardianName}` : ''}, ${o.childName}'s ${o.vaccines.join(', ')} vaccine is still due. ${o.sessionText ?? 'Please'} come to ${o.healthPost}. Vaccines are free. - Khop`;
}

export function childRegisteredSms(o: { lang: Lang; childName: string; healthPost: string }) {
  return o.lang === 'ne'
    ? `खोप: ${o.healthPost}ले ${o.childName}को खोप रेकर्ड बनाएको छ। खोप एप डाउनलोड गरी यही नम्बरबाट लगइन गर्नुहोस्।`
    : `Khop: ${o.healthPost} created a vaccine record for ${o.childName}. Download the Khop app and log in with this number.`;
}

const WEEKDAYS_EN = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

/** H7 templates: overdue reminder and session day, in Nepali and English, signed by the staff member. */
export function buildContactTemplates(o: {
  guardianName: string | null; childName: string; vaccinesNe: string[]; vaccinesEn: string[]; daysLate: number;
  hpNe: string; hpEn: string; staffName: string | null;
  session: { date: Date; startTime: string; endTime: string } | null;
}) {
  const first = o.childName.split(' ')[0];
  const sign = o.staffName ? o.staffName.split(' ')[0] : '';
  const signNe = `${sign ? ` – ${sign},` : ' –'} खोप`;
  const signEn = `${sign ? ` – ${sign},` : ' –'} Khop`;
  const vNe = o.vaccinesNe.length ? ` (${o.vaccinesNe.join(', ')})` : '';
  const vEn = o.vaccinesEn.length ? ` (${o.vaccinesEn.join(', ')})` : '';
  const hello = (lang: Lang) => (lang === 'ne' ? `नमस्ते${o.guardianName ? ` ${o.guardianName.split(' ')[0]} जी` : ''},` : `Namaste${o.guardianName ? ` ${o.guardianName.split(' ')[0]}` : ''},`);
  const whenNe = o.session ? `${weekdayNe(o.session.date)} (${formatBsShort(o.session.date, 'ne')}) ${toNepaliDigits(o.session.startTime)} बजे` : 'खोप दिने दिन';
  const whenEn = o.session ? `${WEEKDAYS_EN[o.session.date.getUTCDay()]} (${formatBsShort(o.session.date, 'en')}) at ${o.session.startTime}` : 'on the next vaccination day';
  return {
    overdue: {
      ne: o.daysLate > 0
        ? `${hello('ne')} ${first}को खोप${vNe} ${toNepaliDigits(o.daysLate)} दिन ढिलो भइसक्यो। कृपया ${whenNe} ${o.hpNe}मा ल्याउनुहोस्।${signNe}`
        : `${hello('ne')} ${first}को खोप${vNe} लगाउने बेला भयो। कृपया ${whenNe} ${o.hpNe}मा ल्याउनुहोस्।${signNe}`,
      en: o.daysLate > 0
        ? `${hello('en')} ${first}'s vaccines${vEn} are ${o.daysLate} days late. Please bring ${first} to ${o.hpEn} ${whenEn}.${signEn}`
        : `${hello('en')} ${first}'s vaccines${vEn} are due. Please bring ${first} to ${o.hpEn} ${whenEn}.${signEn}`,
    },
    session: {
      ne: `${hello('ne')} ${o.hpNe}मा ${whenNe} खोप दिइन्छ। ${first}लाई खोप कार्डसहित ल्याउनुहोस्। खोप निःशुल्क छ।${signNe}`,
      en: `${hello('en')} there is a vaccination session at ${o.hpEn} ${whenEn}. Please bring ${first} and the vaccine card. Vaccines are free.${signEn}`,
    },
  };
}

/** Sent to the in-charge when the Khop admin approves, rejects or suspends their health post. */
export function healthPostDecisionSms(o: { lang: Lang; post: string; decision: 'approved' | 'rejected' | 'suspended'; reason?: string | null }) {
  if (o.lang === 'ne') {
    if (o.decision === 'approved') return `खोप: ${o.post} स्वीकृत भयो। अब आफ्नो फोन नम्बर र पासवर्डले लगइन गर्नुहोस्।`;
    if (o.decision === 'rejected') return `खोप: ${o.post} को दर्ता स्वीकृत भएन। कारण: ${o.reason ?? '-'}। एपमा विवरण सच्याएर फेरि पठाउनुहोस्।`;
    return `खोप: ${o.post} निलम्बन गरिएको छ। ${o.reason ?? ''}`.trim();
  }
  if (o.decision === 'approved') return `Khop: ${o.post} is approved. Log in with your phone number and password.`;
  if (o.decision === 'rejected') return `Khop: ${o.post} was not approved. Reason: ${o.reason ?? '-'}. Edit the details in the app and send it again.`;
  return `Khop: ${o.post} has been suspended. ${o.reason ?? ''}`.trim();
}

/** Temporary password for a new worker or after a reset by the in-charge or admin. */
export function tempPasswordSms(o: { lang: Lang; post: string; phone: string; password: string; isNew: boolean }) {
  return o.lang === 'ne'
    ? `खोप: ${o.isNew ? `${o.post}ले तपाईंको खाता बनायो।` : 'तपाईंको पासवर्ड रिसेट गरियो।'} फोन ${o.phone}, अस्थायी पासवर्ड ${o.password}। पहिलो लगइनमा नयाँ पासवर्ड राख्नुहोस्।`
    : `Khop: ${o.isNew ? `${o.post} created your account.` : 'Your password was reset.'} Phone ${o.phone}, temporary password ${o.password}. You will set a new password when you log in.`;
}
