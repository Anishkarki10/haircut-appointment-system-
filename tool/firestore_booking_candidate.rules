rules_version = '2';
service cloud.firestore {
match /databases/{database}/documents {
function isOwner(userId) {
  return request.auth != null && request.auth.uid == userId;
}
function verified() {
  return request.auth != null && request.auth.token.email_verified == true;
}
function isAdmin() {
  return verified() && (request.auth.token.get('admin', false) == true
      || exists(/databases/$(database)/documents/admins/$(request.auth.uid)));
}
// Service ids from lib/constants/service_catalog.dart. Keep both lists in step.
function catalogIds() {
  return ['haircut', 'beard', 'hair_wash', 'facial_wash', 'facial_treatment',
    'colouring', 'styling', 'other_grooming', 'shaving'];
}
// A list of known service ids, each at most once.
function validServices(services) {
  return services is list && services.size() <= 9
      && services.hasOnly(catalogIds())
      && services.toSet().size() == services.size();
}
// Price of the cheapest chosen service (Rs.), or null when none are chosen.
// Mirrors startingPriceFor() and the catalog prices in service_catalog.dart.
function cheapestPrice(services) {
  return services.hasAny(['hair_wash']) ? 200
      : services.hasAny(['beard']) ? 250
      : services.hasAny(['shaving']) ? 300
      : services.hasAny(['facial_wash', 'other_grooming']) ? 350
      : services.hasAny(['styling']) ? 400
      : services.hasAny(['haircut']) ? 500
      : services.hasAny(['facial_treatment']) ? 1000
      : services.hasAny(['colouring']) ? 1500
      : null;
}
function validUser(userId) {
  let data = request.resource.data;
  return data.keys().hasAll([
    'id', 'firstName', 'lastName', 'name', 'contact', 'email',
    'address', 'profilePhoto', 'appointmentReminders', 'bookingChanges',
    'role', 'shopName', 'title', 'about', 'specialties', 'acceptingClients',
    'services'
  ]) && data.keys().hasOnly([
    'id', 'firstName', 'lastName', 'name', 'contact', 'email',
    'address', 'profilePhoto', 'appointmentReminders', 'bookingChanges',
    'role', 'shopName', 'title', 'about', 'specialties', 'acceptingClients',
    'services', 'approvalStatus'
  ])
      && data.id == userId
      && data.firstName is string && data.firstName.size() > 0 && data.firstName.size() <= 80
      && data.lastName is string && data.lastName.size() > 0 && data.lastName.size() <= 80
      && data.name is string && data.name == data.firstName + ' ' + data.lastName
      && data.contact is string && data.contact.size() <= 30
      && data.email is string && data.email == request.auth.token.email
      && data.address is string && data.address.size() <= 500
      && data.appointmentReminders is bool && data.bookingChanges is bool
      && data.role in ['customer', 'barber']
      && data.shopName is string && data.shopName.size() <= 100
      && (data.role == 'customer' || data.shopName.size() > 0)
      && data.title is string && data.title.size() <= 60
      && data.about is string && data.about.size() <= 180
      && data.specialties is string && data.specialties.size() <= 200
      && data.acceptingClients is bool
      && validServices(data.services)
      && (data.profilePhoto == null || (data.profilePhoto is string && data.profilePhoto.size() <= 524288));
}
// New barbers must start as pending, customers are approved straight away.
function validNewStatus() {
  let data = request.resource.data;
  return (data.role == 'barber' && data.get('approvalStatus', '') == 'pending')
      || (data.role == 'customer' && data.get('approvalStatus', 'approved') == 'approved');
}
// Users can't change their own approval status.
function sameStatus() {
  return request.resource.data.get('approvalStatus', 'approved')
      == resource.data.get('approvalStatus', 'approved');
}
// Admins can only set a barber's status to approved or rejected, nothing else.
function validReview() {
  return resource.data.get('role', 'customer') == 'barber'
      && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['approvalStatus'])
      && request.resource.data.approvalStatus in ['approved', 'rejected'];
}
// Only approved barbers can publish a shop.
function isBarber() {
  let me = get(/databases/$(database)/documents/users/$(request.auth.uid)).data;
  return me.get('role', 'customer') == 'barber'
  && me.get('approvalStatus', 'approved') == 'approved';
}
function validShop(barberId) {
  let data = request.resource.data;
  let keys = ['barberId', 'barberName', 'shopName', 'title', 'specialties',
    'acceptingClients', 'address', 'latitude', 'longitude',
    'services', 'startingPrice'];
  return data.keys().hasAll(keys) && data.keys().hasOnly(keys.concat(['shopPhoto']))
      && (data.get('shopPhoto', null) == null
          || (data.shopPhoto is string && data.shopPhoto.size() > 0 && data.shopPhoto.size() <= 218456))
      && data.barberId == barberId
      && data.barberName is string && data.barberName.size() <= 161
      && data.shopName is string && data.shopName.size() > 0 && data.shopName.size() <= 100
      && data.title is string && data.title.size() <= 60
      && data.specialties is string && data.specialties.size() <= 200
      && data.acceptingClients is bool
      && data.address is string && data.address.size() > 0 && data.address.size() <= 500
      // Same range the customer map accepts (Web Mercator); 0,0 means "no location".
      && data.latitude is number && data.latitude >= -85.05112878 && data.latitude <= 85.05112878
      && data.longitude is number && data.longitude >= -180 && data.longitude <= 180
      && !(data.latitude == 0 && data.longitude == 0)
      && validServices(data.services)
      && data.startingPrice == cheapestPrice(data.services);
}
// Public barber shop listings for the customer map. Each barber owns one.
match /shops/{barberId} {
allow read: if verified();
allow create, update: if isOwner(barberId) && verified() && isBarber() && validShop(barberId);
allow delete: if isOwner(barberId);
}
// One day's hours in minutes after midnight, or null when closed.
function validDay(day) {
  return day == null || (day is map
      && day.keys().hasAll(['open', 'close']) && day.keys().hasOnly(['open', 'close'])
      && day.open is int && day.close is int
      && day.open >= 0 && day.close <= 1440 && day.open < day.close);
}
// Weekly hours, recurring breaks and days off (see barber_schedule_model.dart).
// Rules can't loop over lists, so breaks and daysOff are only size-checked;
// the app ignores any malformed entry when reading.
function validSchedule(barberId) {
  let data = request.resource.data;
  let keys = ['barberId', 'weeklyHours', 'breaks', 'daysOff'];
  let days = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
  let week = data.weeklyHours;
  return data.keys().hasAll(keys) && data.keys().hasOnly(keys)
      && data.barberId == barberId
      && week is map && week.keys().hasAll(days) && week.keys().hasOnly(days)
      && validDay(week.mon) && validDay(week.tue) && validDay(week.wed) && validDay(week.thu)
      && validDay(week.fri) && validDay(week.sat) && validDay(week.sun)
      && data.breaks is list && data.breaks.size() <= 35
      && data.daysOff is list && data.daysOff.size() <= 366;
}
// Barber working schedules. Customers read them to offer only open times.
match /schedules/{barberId} {
allow read: if verified();
allow create, update: if isOwner(barberId) && verified() && isBarber() && validSchedule(barberId);
allow delete: if isOwner(barberId);
}
match /users/{userId} {
allow get: if (isOwner(userId) && verified()) || isAdmin();
allow list: if isAdmin();
allow create: if isOwner(userId) && validUser(userId) && validNewStatus();
// Role and approval status can't be changed by the user.
// Admins can only review barbers (approve/reject).
allow update: if (isOwner(userId) && verified() && validUser(userId)
&& request.resource.data.role == resource.data.get('role', 'customer')
&& sameStatus())
|| (isAdmin() && validReview());
allow delete: if isOwner(userId);
}
// Admins are added by hand in the Firebase console.
// A user can only check whether they are an admin themselves.
match /admins/{userId} {
allow get: if isOwner(userId) && verified();
allow write: if false;
}

// US23: public occupancy is separate from private appointment information.
// US24 will call the transaction at confirmation; selecting a slot never writes.
function bookingPrice(ids) {
  return (ids.hasAny(['haircut']) ? 500 : 0)
      + (ids.hasAny(['beard']) ? 250 : 0)
      + (ids.hasAny(['hair_wash']) ? 200 : 0)
      + (ids.hasAny(['facial_wash']) ? 350 : 0)
      + (ids.hasAny(['facial_treatment']) ? 1000 : 0)
      + (ids.hasAny(['colouring']) ? 1500 : 0)
      + (ids.hasAny(['styling']) ? 400 : 0)
      + (ids.hasAny(['other_grooming']) ? 350 : 0)
      + (ids.hasAny(['shaving']) ? 300 : 0);
}
function bookingMinutes(ids) {
  return (ids.hasAny(['haircut']) ? 30 : 0)
      + (ids.hasAny(['beard']) ? 15 : 0)
      + (ids.hasAny(['hair_wash']) ? 15 : 0)
      + (ids.hasAny(['facial_wash']) ? 20 : 0)
      + (ids.hasAny(['facial_treatment']) ? 45 : 0)
      + (ids.hasAny(['colouring']) ? 60 : 0)
      + (ids.hasAny(['styling']) ? 20 : 0)
      + (ids.hasAny(['other_grooming']) ? 30 : 0)
      + (ids.hasAny(['shaving']) ? 20 : 0);
}
function twoDigits(n) {
  return (n < 10 ? '0' : '') + string(n);
}
function bookingDateKey(day) {
  return string(day.year()) + '-' + twoDigits(day.month()) + '-' + twoDigits(day.day());
}
function blockCount(minutes) {
  return int((minutes + 29) / 30);
}
// At most 9 blocks for the current 255-minute complete service catalog.
function validBookingBlocks(b) {
  let count = blockCount(b.durationMinutes);
  let first = int(b.startMinute / 30);
  return b.startMinute is int && b.startMinute >= 0 && b.startMinute % 30 == 0
      && count >= 1 && count <= 9 && b.startMinute + count * 30 <= 1440
      && b.blocks is list && b.blocks.size() == count && b.blocks[0] == first
      && (count <= 1 || b.blocks[1] == first + 1)
      && (count <= 2 || b.blocks[2] == first + 2)
      && (count <= 3 || b.blocks[3] == first + 3)
      && (count <= 4 || b.blocks[4] == first + 4)
      && (count <= 5 || b.blocks[5] == first + 5)
      && (count <= 6 || b.blocks[6] == first + 6)
      && (count <= 7 || b.blocks[7] == first + 7)
      && (count <= 8 || b.blocks[8] == first + 8);
}
function outsideBreak(breaks, i, weekday, start, end) {
  return i >= breaks.size() || (breaks[i] is map
      && (breaks[i].day != weekday || end <= breaks[i].start || start >= breaks[i].end));
}
// Firestore rules do not support loops. Match the existing 35-break limit.
function outsideAllBreaks(breaks, weekday, start, end) {
  return breaks is list && breaks.size() <= 35
      && outsideBreak(breaks, 0, weekday, start, end)
      && outsideBreak(breaks, 1, weekday, start, end)
      && outsideBreak(breaks, 2, weekday, start, end)
      && outsideBreak(breaks, 3, weekday, start, end)
      && outsideBreak(breaks, 4, weekday, start, end)
      && outsideBreak(breaks, 5, weekday, start, end)
      && outsideBreak(breaks, 6, weekday, start, end)
      && outsideBreak(breaks, 7, weekday, start, end)
      && outsideBreak(breaks, 8, weekday, start, end)
      && outsideBreak(breaks, 9, weekday, start, end)
      && outsideBreak(breaks, 10, weekday, start, end)
      && outsideBreak(breaks, 11, weekday, start, end)
      && outsideBreak(breaks, 12, weekday, start, end)
      && outsideBreak(breaks, 13, weekday, start, end)
      && outsideBreak(breaks, 14, weekday, start, end)
      && outsideBreak(breaks, 15, weekday, start, end)
      && outsideBreak(breaks, 16, weekday, start, end)
      && outsideBreak(breaks, 17, weekday, start, end)
      && outsideBreak(breaks, 18, weekday, start, end)
      && outsideBreak(breaks, 19, weekday, start, end)
      && outsideBreak(breaks, 20, weekday, start, end)
      && outsideBreak(breaks, 21, weekday, start, end)
      && outsideBreak(breaks, 22, weekday, start, end)
      && outsideBreak(breaks, 23, weekday, start, end)
      && outsideBreak(breaks, 24, weekday, start, end)
      && outsideBreak(breaks, 25, weekday, start, end)
      && outsideBreak(breaks, 26, weekday, start, end)
      && outsideBreak(breaks, 27, weekday, start, end)
      && outsideBreak(breaks, 28, weekday, start, end)
      && outsideBreak(breaks, 29, weekday, start, end)
      && outsideBreak(breaks, 30, weekday, start, end)
      && outsideBreak(breaks, 31, weekday, start, end)
      && outsideBreak(breaks, 32, weekday, start, end)
      && outsideBreak(breaks, 33, weekday, start, end)
      && outsideBreak(breaks, 34, weekday, start, end);
}
function fitsSchedule(b) {
  let schedule = get(/databases/$(database)/documents/schedules/$(b.barberId)).data;
  let weekday = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'][b.day.dayOfWeek() - 1];
  let hours = schedule.weeklyHours[weekday];
  let end = b.startMinute + blockCount(b.durationMinutes) * 30;
  return schedule.barberId == b.barberId && hours != null && validDay(hours)
  && b.startMinute >= hours.open && end <= hours.close
  && !schedule.daysOff.hasAny([b.date])
  && outsideAllBreaks(schedule.breaks, weekday, b.startMinute, end);
}
function validBookingDates(b) {
  let today = (request.time + duration.time(5, 45, 0, 0)).date();
  return b.day is timestamp && b.day == b.day.date()
      && b.day >= today && b.day <= today + duration.value(60, 'd')
      && b.date == bookingDateKey(b.day)
      && b.startTime is int && b.startTime == b.day.toMillis() - 20700000 + b.startMinute * 60000
      && b.startTime > request.time.toMillis()
      && b.endTime == b.startTime + b.durationMinutes * 60000
      && b.reservedUntil == b.startTime + blockCount(b.durationMinutes) * 1800000;
}
function validNewBooking(b, bookingId) {
  let customer = get(/databases/$(database)/documents/users/$(request.auth.uid)).data;
  let barber = get(/databases/$(database)/documents/users/$(b.barberId)).data;
  let shop = get(/databases/$(database)/documents/shops/$(b.barberId)).data;
  let day = getAfter(/databases/$(database)/documents/bookingDays/$(b.barberId)/dates/$(b.date)).data;
  let keys = ['customerId','customerName','customerPhone','barberId','barberName','shopName',
  'serviceIds','service','price','durationMinutes','date','day','startMinute','startTime',
  'endTime','reservedUntil','blocks','status','notes','createdAt'];
  return b.keys().hasAll(keys) && b.keys().hasOnly(keys)
  && customer.get('role', 'customer') == 'customer'
  && customer.get('approvalStatus', 'approved') == 'approved'
  && b.customerId == request.auth.uid && b.customerName == customer.name && b.customerPhone == customer.contact
  && barber.get('role', 'customer') == 'barber' && barber.get('approvalStatus', 'approved') == 'approved'
  && b.barberId == shop.barberId && b.barberName == shop.barberName && b.shopName == shop.shopName
  && shop.acceptingClients == true
  && validServices(b.serviceIds) && b.serviceIds.size() > 0 && shop.services.hasAll(b.serviceIds)
  && b.service is string && b.service.size() > 0 && b.service.size() <= 500
  && b.price is int && b.price == bookingPrice(b.serviceIds)
  && b.durationMinutes is int && b.durationMinutes == bookingMinutes(b.serviceIds)
  && validBookingBlocks(b) && validBookingDates(b) && fitsSchedule(b)
  && b.status == 'confirmed' && b.notes is string && b.notes.size() <= 500
  && b.createdAt == request.time
  && day.lastBookingId == bookingId && day.occupied.hasAll(b.blocks);
}
// Only add a previously free set of blocks, paired with a new booking.
// No client may remove or overwrite a reserved block in US23.
function validOccupiedChange(barberId, dateId, old) {
  let data = request.resource.data;
  let bookingId = data.lastBookingId;
  let b = getAfter(/databases/$(database)/documents/bookings/$(bookingId)).data;
  return data.keys().hasAll(['occupied', 'lastBookingId'])
  && data.keys().hasOnly(['occupied', 'lastBookingId'])
  && bookingId is string && bookingId.matches('^[A-Za-z0-9]{20}$')
  && !exists(/databases/$(database)/documents/bookings/$(bookingId))
  && b.customerId == request.auth.uid && b.barberId == barberId && b.date == dateId
  && b.status == 'confirmed' && b.createdAt == request.time
  && data.occupied is list && data.occupied.size() <= 48
  && data.occupied.toSet().size() == data.occupied.size()
  && !old.hasAny(b.blocks) && data.occupied.hasAll(old) && data.occupied.hasAll(b.blocks)
  && data.occupied.size() == old.size() + b.blocks.size();
}
match /bookingDays/{barberId}/dates/{dateId} {
// No customer identity or notes in this public occupancy document.
allow get: if verified();
allow create: if verified() && validOccupiedChange(barberId, dateId, []);
allow update: if verified() && validOccupiedChange(barberId, dateId, resource.data.occupied);
allow delete, list: if false;
}
match /bookings/{bookingId} {
allow get, list: if verified() && (resource.data.customerId == request.auth.uid
|| resource.data.barberId == request.auth.uid || isAdmin());
allow create: if verified() && validNewBooking(request.resource.data, bookingId);
// Cancellation and rescheduling need their own atomic rules in US26/27.
allow update, delete: if false;
}
}
}