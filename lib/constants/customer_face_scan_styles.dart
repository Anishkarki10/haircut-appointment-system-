// Used by Customer · Face Scan and My Styles.
// Matches face shapes with haircut examples and reasons.
// US20, US54, US55: Reuse the same style catalog in results and My Styles.
import '../model/customer_face_scan_result.dart';
import '../model/customer_haircut_style.dart';

const frenchCrop = CustomerHaircutStyle(
  id: 'french_crop', name: 'French crop',
  reason: 'A short textured front gives the hairstyle a balanced outline.',
  aliases: ['french crop', 'textured crop'],
);
const sidePart = CustomerHaircutStyle(
  id: 'side_part', name: 'Side part',
  reason: 'A clean part adds structure without needing much height.',
  aliases: ['side part', 'side parted haircut'],
);
const quiff = CustomerHaircutStyle(
  id: 'quiff', name: 'Textured quiff',
  reason: 'Volume on top creates a longer-looking outline.',
  aliases: ['textured quiff', 'quiff'],
);
const crewCut = CustomerHaircutStyle(
  id: 'crew_cut', name: 'Crew cut',
  reason: 'Short, neat sides keep the focus on the natural face shape.',
  aliases: ['crew cut'],
);
const taperFade = CustomerHaircutStyle(
  id: 'low_taper_fade', name: 'Low taper fade',
  reason: 'A gradual taper softens the sides while keeping some length on top.',
  aliases: ['low taper fade', 'low taper'],
);
const fringe = CustomerHaircutStyle(
  id: 'side_swept_fringe', name: 'Side-swept fringe',
  reason: 'A diagonal fringe softens the outline and reduces visible forehead height.',
  aliases: ['side swept fringe', 'side swept bangs'],
);

const customerHaircutStyles = [
  frenchCrop, sidePart, quiff, crewCut, taperFade, fringe,
];

// US20: Suggest four styles for each shape. These are style ideas, not rules.
List<CustomerHaircutStyle> stylesForFaceShape(CustomerFaceShape shape) {
  switch (shape) {
    case CustomerFaceShape.oval:
      return [sidePart, frenchCrop, quiff, taperFade];
    case CustomerFaceShape.round:
      return [quiff, sidePart, crewCut, taperFade];
    case CustomerFaceShape.square:
      return [crewCut, taperFade, frenchCrop, sidePart];
    case CustomerFaceShape.oblong:
      return [fringe, frenchCrop, sidePart, crewCut];
    case CustomerFaceShape.heart:
      return [fringe, frenchCrop, taperFade, sidePart];
    case CustomerFaceShape.diamond:
      return [fringe, frenchCrop, sidePart, quiff];
  }
}
