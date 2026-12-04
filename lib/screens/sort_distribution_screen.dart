
import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../models/customer_model.dart';
import '../services/data_service.dart';

const Color kOrange = Color(0xFFF0883E);
const Color kDanger = Color(0xFFE53935);

class SortDistributionScreen extends StatefulWidget {
  final String customerId;

  /// الوجبة المفتوحة بشاشة الفرز؛ تُختار تلقائياً إذا كان العميل بلا وجبة.
  final int? initialBatchId;

  const SortDistributionScreen({
    Key? key,
    required this.customerId,
    this.initialBatchId,
  }) : super(key: key);

  @override
  State<SortDistributionScreen> createState() =>
      _SortDistributionScreenState();
}

class _SortDistributionScreenState
    extends State<SortDistributionScreen> {
  int? _selectedBatchId;
  final Set<int> _selectedShelves = {};

  @override
  void initState() {
    super.initState();

    final customer =
        DataService.instance.getCustomerById(widget.customerId);

    if (customer != null) {
      _selectedBatchId = customer.assignedBatch ?? widget.initialBatchId;
      _selectedShelves.addAll(customer.shelfNumbers);
    }
  }

  BoxDecoration _neumorphicDecoration({
    Color? color,
    double radius = 16,
  }) {
    return BoxDecoration(
      color: color ?? kSurfaceColor,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: Colors.white.withOpacity(0.05),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.5),
          blurRadius: 10,
          offset: const Offset(0, 5),
        ),
      ],
    );
  }

  void _showSnack(String msg, Color color) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  BatchModel? _getSelectedBatch() {
    if (_selectedBatchId == null) return null;

    for (final b in DataService.instance.batches) {
      if (b.id == _selectedBatchId) return b;
    }

    return null;
  }

  String _batchLabel(BatchModel batch) {
    if (batch.name.isNotEmpty) return batch.name;

    const arabic = [
      'الأولى',
      'الثانية',
      'الثالثة',
      'الرابعة',
      'الخامسة'
    ];

    if (batch.id >= 0 && batch.id < arabic.length) {
      return 'الوجبة ${arabic[batch.id]}';
    }

    return 'الوجبة ${batch.id + 1}';
  }

  Future<void> _openBatchesSheet() async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: kSurfaceColor,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(24),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(
                top: 12,
                bottom: 12,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'الوجبات',
                    style: TextStyle(
                      color: kTextPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        ...DataService.instance.batches.map((b) {
                          final isSelected =
                              b.id == _selectedBatchId;

                          return ListTile(
                            selected: isSelected,
                            selectedTileColor:
                                kPrimary.withOpacity(0.12),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(12),
                            ),
                            leading: Icon(
                              isSelected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked,
                              color: isSelected
                                  ? kPrimary
                                  : kTextSecondary,
                            ),
                            title: Text(
                              _batchLabel(b),
                              style: TextStyle(
                                color: isSelected
                                    ? kPrimary
                                    : kTextPrimary,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                            subtitle: Text(
                              '${b.shelvesCount} رف',
                              style: const TextStyle(
                                color: kTextSecondary,
                                fontSize: 11,
                              ),
                            ),
                            onTap: () {
                              setState(() {
                                _selectedBatchId = b.id;
                                _selectedShelves.clear();
                              });

                              Navigator.pop(ctx);
                            },
                          );
                        }),
                        const Divider(color: Colors.white10),
                        if (DataService.instance.batches.length >=
                            DataService.instance.maxBatches)
                          const ListTile(
                            leading: Icon(
                              Icons.block,
                              color: kTextSecondary,
                            ),
                            title: Text(
                              'وصلت للحد الأقصى (5 وجبات)',
                              style: TextStyle(
                                color: kTextSecondary,
                                fontSize: 13,
                              ),
                            ),
                          )
                        else
                          ListTile(
                            leading: const Icon(
                              Icons.add_circle_outline,
                              color: kPrimary,
                            ),
                            title: const Text(
                              'وجبة جديدة',
                              style: TextStyle(
                                color: kPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onTap: () {
                              final newBatch =
                                  DataService.instance.addBatch();

                              if (newBatch == null) {
                                Navigator.pop(ctx);
                                _showSnack(
                                  'وصلت للحد الأقصى (5 وجبات)',
                                  kDanger,
                                );
                                return;
                              }

                              setState(() {
                                _selectedBatchId = newBatch.id;
                                _selectedShelves.clear();
                              });

                              Navigator.pop(ctx);

                              _showSnack(
                                'تم إنشاء ${_batchLabel(newBatch)}',
                                kPrimary,
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openShelvesPicker() async {
    final batch = _getSelectedBatch();

    if (batch == null) {
      _showSnack('اختر وجبة أولاً', kDanger);
      return;
    }

    final myName =
        DataService.instance.getCustomerById(widget.customerId)
                ?.primaryName ??
            '';

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setInner) {
            final occupied =
                DataService.instance.getOccupiedShelves(batch.id);

            return Container(
              decoration: const BoxDecoration(
                color: kSurfaceColor,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'اختر الرفوف — ${_batchLabel(batch)}',
                        style: const TextStyle(
                          color: kTextPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'أزرق = رفوفك، رمادي = فارغ، برتقالي = مشغول',
                        style: TextStyle(
                          color: kTextSecondary,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Flexible(
                        child: SingleChildScrollView(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: List.generate(
                              batch.shelvesCount,
                              (i) {
                                final shelfNo = i + 1;
                                final isMine =
                                    _selectedShelves.contains(shelfNo);

                                final owner = occupied[shelfNo];

                                final isOccupiedByOther =
                                    owner != null && owner != myName;

                                Color bg;
                                Color fg;

                                if (isMine) {
                                  bg = kPrimary;
                                  fg = Colors.white;
                                } else if (isOccupiedByOther) {
                                  bg = kOrange.withOpacity(0.25);
                                  fg = kOrange;
                                } else {
                                  bg = Colors.white.withOpacity(0.05);
                                  fg = kTextSecondary;
                                }

                                return InkWell(
                                  borderRadius:
                                      BorderRadius.circular(10),
                                  onTap: () async {
                                    if (isMine) {
                                      setInner(
                                        () => _selectedShelves
                                            .remove(shelfNo),
                                      );
                                      setState(() {});
                                    } else if (isOccupiedByOther) {
                                      final ok =
                                          await _confirmDisplace(owner!);

                                      if (ok == true) {
                                        setInner(
                                          () => _selectedShelves
                                              .add(shelfNo),
                                        );
                                        setState(() {});
                                      }
                                    } else {
                                      setInner(
                                        () => _selectedShelves
                                            .add(shelfNo),
                                      );
                                      setState(() {});
                                    }
                                  },
                                  child: Container(
                                    width: 56,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: bg,
                                      borderRadius:
                                          BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isMine
                                            ? kPrimary
                                            : Colors.white
                                                .withOpacity(0.1),
                                        width: 1,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '$shelfNo',
                                      style: TextStyle(
                                        color: fg,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            'تم',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<bool?> _confirmDisplace(String ownerName) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kSurfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: const Text(
          'رف مشغول',
          style: TextStyle(
            color: kTextPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        content: Text(
          'هذا الرف مشغول بـ ($ownerName). هل تريد إزاحته؟',
          style: const TextStyle(
            color: kTextSecondary,
            fontSize: 14,
            height: 1.5,
          ),
          textAlign: TextAlign.center,
        ),
        actionsPadding: const EdgeInsets.only(
          bottom: 16,
          left: 16,
          right: 16,
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'إلغاء',
                    style: TextStyle(
                      color: kTextSecondary,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kDanger,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'إزاحة',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _onSave() {
    final customer =
        DataService.instance.getCustomerById(widget.customerId);

    if (customer == null) return;

    if (_selectedBatchId == null) {
      if (_selectedShelves.isEmpty) {
        for (final s in List<int>.from(customer.shelfNumbers)) {
          DataService.instance.removeShelf(widget.customerId, s);
        }

        _showSnack('تم مسح التعيينات', kPrimary);
        Navigator.pop(context);
        return;
      }

      _showSnack('اختر وجبة أولاً', kDanger);
      return;
    }

    // التحقق من تغيير الوجبة
    final isChangingBatch =
        customer.assignedBatch != _selectedBatchId;

    // نقل لوجبة ثانية بدون اختيار رف: أول رف فارغ بالوجبة الجديدة تلقائياً،
    // وإذا كانت الوجبة ممتلئة يُرفض الحفظ ويبقى العميل بمكانه.
    int? autoShelf;
    if (isChangingBatch && _selectedShelves.isEmpty) {
      autoShelf =
          DataService.instance.getFirstFreeShelf(_selectedBatchId!);

      if (autoShelf == null) {
        final full = _getSelectedBatch();
        _showSnack(
          '${full != null ? _batchLabel(full) : 'الوجبة المختارة'} ممتلئة، اختر وجبة أخرى',
          kDanger,
        );
        return;
      }
    }

    final oldShelves = List<int>.from(customer.shelfNumbers);

    // عند تغيير الوجبة نحذف جميع رفوف الوجبة القديمة
    // وعند البقاء في نفس الوجبة نحذف الرفوف الملغاة فقط
    for (final s in oldShelves) {
      if (isChangingBatch || !_selectedShelves.contains(s)) {
        DataService.instance.removeShelf(widget.customerId, s);
      }
    }

    final displaced = <String>[];

    final shelvesToAssign = autoShelf != null
        ? <int>[autoShelf]
        : (_selectedShelves.toList()..sort());

    for (final s in shelvesToAssign) {
      final names = DataService.instance.assignShelf(
        widget.customerId,
        _selectedBatchId!,
        s,
      );

      for (final n in names) {
        if (!displaced.contains(n)) displaced.add(n);
      }
    }

    // العملاء الذين أُزيحت رفوفهم: يأخذون فوراً أول رف فارغ بنفس الوجبة،
    // ثم بأول وجبة فيها مكان، وإلا يبقون بلا رف مع إشعار.
    final reseatNotes = <String>[];
    for (final id in DataService.instance.takeDisplacedCustomerIds()) {
      final note = DataService.instance.reseatCustomer(
        id,
        preferredBatchId: _selectedBatchId!,
      );
      if (note != null) reseatNotes.add(note);
    }

    if (displaced.isNotEmpty) {
      final movedText =
          reseatNotes.isNotEmpty ? ' — ${reseatNotes.join('، ')}' : '';
      _showSnack(
        'تم الحفظ — تمت إزاحة: ${displaced.join('، ')}$movedText',
        kOrange,
      );
    } else if (autoShelf != null) {
      final target = _getSelectedBatch();
      _showSnack(
        'تم النقل إلى ${target != null ? _batchLabel(target) : 'الوجبة'} — رف $autoShelf',
        kPrimary,
      );
    } else {
      _showSnack('تم الحفظ', kPrimary);
    }

    Navigator.pop(context);
  }

  // بطاقة معلومات العميل
  Widget _buildCustomerCard(dynamic customer) {
    final operations =
        DataService.instance.getVisibleOpsCount(customer.id);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _neumorphicDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: kPrimary.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: kPrimary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'اسم العميل',
                      style: TextStyle(
                        color: kTextSecondary,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      customer.primaryName,
                      style: const TextStyle(
                        color: kTextPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Divider(
              color: Colors.white.withOpacity(0.08),
              height: 1,
            ),
          ),
          Row(
            children: [
              const Icon(
                Icons.receipt_long_outlined,
                color: kTextSecondary,
                size: 19,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'عدد العمليات',
                  style: TextStyle(
                    color: kTextSecondary,
                    fontSize: 13,
                  ),
                ),
              ),
              Text(
                '$operations عملية',
                style: const TextStyle(
                  color: kTextPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // عنوان القسم
  Widget _buildSectionTitle(String title, IconData? icon) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, color: kPrimary, size: 19),
          const SizedBox(width: 8),
        ],
        Text(
          title,
          style: const TextStyle(
            color: kTextPrimary,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // بطاقة اختيار الوجبة
  Widget _buildBatchCard(BatchModel? batch) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _neumorphicDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildSectionTitle(
                  'الوجبة',
                  null,
                ),
              ),
              TextButton.icon(
                onPressed: _openBatchesSheet,
                icon: const Icon(
                  Icons.edit_outlined,
                  color: kPrimary,
                  size: 17,
                ),
                label: const Text(
                  'اختيار / إضافة',
                  style: TextStyle(
                    color: kPrimary,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (batch == null)
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: kTextSecondary.withOpacity(0.8),
                  size: 18,
                ),
                const SizedBox(width: 8),
                const Text(
                  'لم يتم اختيار وجبة بعد',
                  style: TextStyle(
                    color: kTextSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                _buildChip(_batchLabel(batch)),
                const SizedBox(width: 8),
                Text(
                  '${batch.shelvesCount} رف',
                  style: const TextStyle(
                    color: kTextSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // بطاقة الرفوف المختارة
  Widget _buildShelvesCard() {
    final shelves = _selectedShelves.toList()..sort();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _neumorphicDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildSectionTitle(
                  'الرفوف المختارة',
                  Icons.inventory_2_outlined,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: kPrimary.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${shelves.length} رف',
                  style: const TextStyle(
                    color: kPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (shelves.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 16,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.035),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withOpacity(0.06),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: kTextSecondary,
                    size: 19,
                  ),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'لم يتم اختيار رفوف بعد',
                      style: TextStyle(
                        color: kTextSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: shelves
                  .map((s) => _buildChip('رف $s'))
                  .toList(),
            ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 45,
            child: OutlinedButton.icon(
              onPressed:
                  _selectedBatchId == null ? null : _openShelvesPicker,
              icon: const Icon(Icons.tune, size: 18),
              label: const Text(
                'تعديل الرفوف',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: kPrimary,
                disabledForegroundColor: kTextSecondary,
                side: BorderSide(
                  color: _selectedBatchId == null
                      ? Colors.white12
                      : kPrimary.withOpacity(0.4),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: kPrimary.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: kPrimary.withOpacity(0.3),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: kPrimary,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListenableBuilder(
        listenable: DataService.instance,
        builder: (context, _) {
          final customer =
              DataService.instance.getCustomerById(widget.customerId);

          final batch = _getSelectedBatch();

          return Scaffold(
            backgroundColor: kScaffoldBg,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              centerTitle: true,
              toolbarHeight: 65,
              leadingWidth: 65,
              leading: Center(
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(50),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF1C2733),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              title: const Text(
                'توزيع الرفوف',
                style: TextStyle(
                  color: kTextPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            body: customer == null
                ? const Center(
                    child: Text(
                      'العميل غير موجود',
                      style: TextStyle(color: kTextSecondary),
                    ),
                  )
                : SafeArea(
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(
                              14,
                              8,
                              14,
                              16,
                            ),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                // معلومات العميل
                                _buildCustomerCard(customer),
                                const SizedBox(height: 18),

                                // الرفوف المختارة
                                _buildShelvesCard(),
                                const SizedBox(height: 16),

                                // الوجبة
                                _buildBatchCard(batch),
                              ],
                            ),
                          ),
                        ),

                        // أزرار الحفظ والإلغاء
                        Container(
                          padding: const EdgeInsets.fromLTRB(
                            14,
                            12,
                            14,
                            10,
                          ),
                          decoration: BoxDecoration(
                            color: kScaffoldBg,
                            border: Border(
                              top: BorderSide(
                                color: Colors.white.withOpacity(0.06),
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 52,
                                  child: OutlinedButton(
                                    onPressed: () =>
                                        Navigator.pop(context),
                                    style: OutlinedButton.styleFrom(
                                      side: BorderSide(
                                        color: Colors.white
                                            .withOpacity(0.2),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: const Text(
                                      'إلغاء',
                                      style: TextStyle(
                                        color: kTextSecondary,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: SizedBox(
                                  height: 52,
                                  child: ElevatedButton.icon(
                                    onPressed: _onSave,
                                    icon: const Icon(
                                      Icons.check_circle_outline,
                                      size: 19,
                                      color: Colors.white,
                                    ),
                                    label: const Text(
                                      'حفظ التوزيع',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: kPrimary,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(14),
                                      ),
                                      elevation: 0,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          );
        },
      ),
    );
  }
}
