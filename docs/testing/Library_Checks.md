Browser: Chrome
OS: Windows 11
Tested commit and date: not recorded by the original tester.

## Case 1
Action: Search "Mint"
Expected: Mint appears only.
Actual: Mint appeared. No unrelated plants shown.
Result: PASS

## Case 2
Action: Category "Other"
Expected: No matching plants. Search text remains after clearing filter.
Actual: No plants shown. Search text stayed.
Result: PASS

## Case 3
Action: Clear search
Expected: Full sample list returns.
Actual: Sample list returned.
Result: PASS

## Case 4
Action: Balcony (edible / herb) + Easy
Expected: Mint shown. Chili hidden.
Actual: Mint shown. Chili hidden.
Result: PASS

## Case 5
Action: Cancel filter changes
Expected: Previous filters stay applied.
Actual: Previous results stayed.
Result: PASS
