/// Known Indian bank & wallet DLT SMS sender codes mapped to display names.
class BankCodes {
  const BankCodes._();

  /// Map of canonical SMS sender code fragments to human-readable bank names.
  static const Map<String, String> senderBankMap = <String, String>{
    'HDFCBK': 'HDFC Bank',
    'HDFC': 'HDFC Bank',
    'SBIUPI': 'State Bank of India',
    'SBIPSG': 'State Bank of India',
    'SBIINB': 'State Bank of India',
    'ATMSBI': 'State Bank of India',
    'CBSSBI': 'State Bank of India',
    'SBI': 'State Bank of India',
    'ICICIB': 'ICICI Bank',
    'ICICI': 'ICICI Bank',
    'AXISBK': 'Axis Bank',
    'AXIS': 'Axis Bank',
    'KOTAKB': 'Kotak Mahindra Bank',
    'KOTAK': 'Kotak Mahindra Bank',
    'PNBSMS': 'Punjab National Bank',
    'PNB': 'Punjab National Bank',
    'BOBTXN': 'Bank of Baroda',
    'BOB': 'Bank of Baroda',
    'CANBNK': 'Canara Bank',
    'CANARA': 'Canara Bank',
    'IDFCFB': 'IDFC First Bank',
    'IDFC': 'IDFC First Bank',
    'YESBNK': 'Yes Bank',
    'YESBK': 'Yes Bank',
    'INDUSB': 'IndusInd Bank',
    'INDUS': 'IndusInd Bank',
    'PAYTMB': 'Paytm Payments Bank',
    'PYTM': 'Paytm Payments Bank',
    'UNIONB': 'Union Bank of India',
    'UBI': 'Union Bank of India',
    'IOBCHN': 'Indian Overseas Bank',
    'FEDBNK': 'Federal Bank',
    'FEDRAL': 'Federal Bank',
    'RBLBNK': 'RBL Bank',
    'SCBANK': 'Standard Chartered',
    'CITIBK': 'Citibank',
    'HSBCBK': 'HSBC India',
    'AIRTPB': 'Airtel Payments Bank',
    'JIOPB': 'Jio Payments Bank',
    'AUFB': 'AU Small Finance Bank',
    'KARB': 'Karnataka Bank',
    'SIBSMS': 'South Indian Bank',
    'MAHABK': 'Bank of Maharashtra',
    'CENTBK': 'Central Bank of India',
    'UCOBNK': 'UCO Bank',
    'BANDHN': 'Bandhan Bank',
    'GPAY': 'Google Pay',
    'PHONEP': 'PhonePe',
  };

  /// Default list of known bank/wallet sender suffixes enabled for filtering.
  static List<String> get defaultSenderCodes => senderBankMap.keys.toList();
}
