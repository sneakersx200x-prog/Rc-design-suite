// How the internal-force screen is used, tab by tab.
//
// One screen, five tabs, five different flows: a beam, a truss, a free frame,
// the building's own line frame, and a hall frame. A single guide that covered
// all five would be the paragraph he does not read, so each tab has its own
// flow line and its own steps, and the row above the tab shows the one he is
// on.
//
// The sentences here are English keys; their Arabic twins are in the dictionary
// and `UsageGuide.localized` is the one place the language is chosen, because a
// const guide cannot call tr() while it is being built.
import '../design/usage_guide.dart';

const UsageGuide beamGuide = UsageGuide(
  title: 'Beams tab guide',
  subtitle: 'N · Q · M and the influence lines',
  flow:
      '1) Pick the support type 2) Pick the load type and place it 3) Tap "Add" '
      '4) Pick the load from the list and move it with the slider, or drag it '
      'on the drawing.',
  steps: [
    UsageStep(
      '1',
      'Support type',
      'Simply supported, cantilever, two spans, three or four spans, or fixed '
          'both ends. This is what sets the beam shape and the number of '
          'reactions.',
    ),
    UsageStep(
      '2',
      'Load type',
      'Point, distributed, or moment. The shape follows the type: distributed '
          'asks for a length, moment asks for its value.',
    ),
    UsageStep(
      '3',
      'The drawing is the control panel',
      'Tap any support to change its type on its own. Tap an added load to '
          'select it. Drag the selected load along the beam and it moves, and '
          'the numbers follow the drag.',
    ),
    UsageStep(
      '4',
      'The slider and the box',
      'Every value has a slider and a box beside it: the slider moves it as you '
          'drag, and the box writes the number exactly. Both are the same '
          'value.',
    ),
    UsageStep(
      '5',
      'Add this load to the beam',
      'It turns the load on the sliders into a fixed load on the beam, and '
          'selects it at once. After that the sliders edit the selected load '
          'instead of making a new one.',
    ),
    UsageStep(
      '6',
      'The load list',
      'Every added load sits under the drawing: tap it to select it (it takes a '
          'colour on the drawing), and "delete" removes it. The slider edits '
          'only the selected one.',
    ),
    UsageStep(
      '7',
      'The reading section',
      'The slider sets where the shear and the moment are read, and the dashed '
          'line on the drawing is the same place.',
    ),
    UsageStep(
      '8',
      'The diagrams and the influence lines',
      'M and Q under the drawing, and the influence lines under them: a unit '
          'load travelling the span, each drawing at its own scale.',
    ),
    UsageStep(
      '9',
      'The load cases',
      'Every span carries its dead and live load, and the envelope gathers the '
          'cases and gives the largest and the smallest value.',
    ),
  ],
  notes: [
    'The beam carries vertical load only, so N = 0 at every section.',
    'Pin and roller give the same numbers in a beam with vertical loads; the '
        'difference shows in the frame.',
  ],
);

const UsageGuide trussGuide = UsageGuide(
  title: 'Trusses tab guide',
  subtitle: 'Joints and members · tension and compression · influence lines',
  flow:
      '1) Pick the shape or build a free truss 2) Add the joints 3) Connect the '
      'members 4) Set the pin and the roller - and the numbers come out on '
      'their own.',
  steps: [
    UsageStep(
      '1',
      'Shape',
      'Warren, Pratt, Howe or free. The ready shapes change by the number of '
          'panels and by their length and height on the sliders.',
    ),
    UsageStep(
      '2',
      'Joints',
      'Every joint has an x box and a y box. There is no line where you write '
          'coordinates: you can type the two numbers, or tap the drawing to add '
          'a joint where you tapped.',
    ),
    UsageStep(
      '3',
      'Members',
      'Every member runs from joint to joint, from two lists. "Delete" removes '
          'the member, and joints left unconnected stay visible.',
    ),
    UsageStep(
      '4',
      'Supports',
      'The pin and the roller are set by joint. If both sit on the same joint '
          'or on the same vertical, the screen says why and gives no numbers.',
    ),
    UsageStep(
      '5',
      'The unit load path',
      'The influence line is read on a path: the bottom chord by default, or '
          'from joint to joint with the two sliders.',
    ),
    UsageStep(
      '6',
      'The forces',
      'Every member in its colour: tension or compression, with the number on '
          'the member itself. The member table under them gives the largest '
          'tension and the largest compression.',
    ),
  ],
  notes: [
    'A free truss has to be statically determinate (m + r = 2j) before numbers '
        'come out.',
    'A joint added from the drawing takes the place you tapped, so it moves as '
        'you draw.',
  ],
);

const UsageGuide frameGuide = UsageGuide(
  title: 'Frame tab guide',
  subtitle: 'Joints, members and sections',
  flow:
      '1) Tap a joint or a member on the drawing 2) Change the support, the '
      'load or the size from the card that appears 3) Drag the joint itself if '
      'you want to change the shape.',
  steps: [
    UsageStep(
      '1',
      'The joint',
      'Tap a joint: you set its support (fixed, pin, roller, none) and its '
          'vertical load.',
    ),
    UsageStep(
      '2',
      'The member',
      'Tap a member: its width and depth on the sliders, its length and angle '
          'by typing. Splitting the member from the drawing adds a joint on the '
          'member itself.',
    ),
    UsageStep(
      '3',
      'Shape',
      '"Example frame" brings back the default shape, and "delete member" and '
          '"delete joint" remove the one you selected.',
    ),
    UsageStep(
      '4',
      'The slider and the box',
      'The slab thickness and the sections: every value has a slider and a box, '
          'and both are the same number.',
    ),
  ],
);

const UsageGuide buildingFrameGuide = UsageGuide(
  title: 'Building frame tab guide',
  subtitle: 'A frame line from the project data',
  flow:
      '1) Pick the X or Y axis 2) Pick the frame line 3) Pick the column base - '
      'and the rest is read from the project.',
  steps: [
    UsageStep(
      '1',
      'The axis and the line',
      'Every frame line comes from the project data: the spans and the levels '
          'from the project screen, not typed here.',
    ),
    UsageStep(
      '2',
      'The column base',
      'Fixed or pinned. This sets the base moments and how the moments are '
          'shared onto the beams.',
    ),
    UsageStep(
      '3',
      'The sections',
      'The column and beam sections come from the design engine itself, so the '
          'frame solves with the section the sheet designs with.',
    ),
    UsageStep(
      '4',
      'The numbers',
      'The total load, Σ base reactions, the difference and the largest moment - '
          'with the rest of the equilibrium.',
    ),
  ],
  notes: [
    'The screen needs an open project with its dimensions; without one it says '
        '"missing inputs".',
  ],
);

const UsageGuide hallFrameGuide = UsageGuide(
  title: 'Hall frame tab guide',
  subtitle: 'One span · the connection type from the soil',
  flow:
      '1) Pick the soil 2) Pick the system, the type and the slope 3) Move the '
      'span and the height - and the depth and the connection are computed.',
  steps: [
    UsageStep(
      '1',
      'The soil',
      'Weak or stiff: it suggests the connection type and the system, and the '
          'decision shows in the line under it.',
    ),
    UsageStep(
      '2',
      'The system',
      'An ordinary frame or an independent rigid frame (monolithic). Monolithic '
          'forces a fixed base.',
    ),
    UsageStep(
      '3',
      'The type and the slope',
      'The number of hinges, and whether the span is level or sloping. The '
          'ratio applies to the sloping span L′.',
    ),
    UsageStep(
      '4',
      'The dimensions',
      'The apex height, the span, the column height, the secondary-beam bay: '
          'all of them on the slider and the box.',
    ),
    UsageStep(
      '5',
      'The depth and the connection',
      'The beam depth and the column depth come from the ratio, and you can pin '
          'them or change them.',
    ),
  ],
);

/// The guide that belongs to the tab on screen.
UsageGuide influenceGuideForTab(int tab) => switch (tab) {
  0 => beamGuide,
  1 => trussGuide,
  2 => frameGuide,
  3 => buildingFrameGuide,
  _ => hallFrameGuide,
};
