import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/profile/presentation/cubit/addresses_cubit.dart';
import 'package:matjary/features/profile/presentation/cubit/addresses_state.dart';

import '../../helpers/fake_checkout_repository.dart';

void main() {
  const home = DeliveryAddress(
    id: 'addr-home',
    label: 'Home',
    isDefault: true,
    recipientName: 'Demo Customer',
    phone: '01012345678',
    governorateCode: 'cairo',
    city: 'Nasr City',
    street: 'Abbas El Akkad',
    latitude: 30.0511,
    longitude: 31.3656,
  );
  const work = DeliveryAddress(
    id: 'addr-work',
    label: 'Work',
    recipientName: 'Demo Customer',
    phone: '01012345678',
    governorateCode: 'giza',
    city: 'Dokki',
    street: 'Tahrir',
    latitude: 30.0383,
    longitude: 31.2118,
  );

  late FakeCheckoutRepository repository;
  late AddressesCubit cubit;

  setUp(() {
    repository = FakeCheckoutRepository(addresses: [home, work]);
    cubit = AddressesCubit(repository);
  });

  tearDown(() => cubit.close());

  test('load lists addresses default first with the rates', () async {
    await cubit.load();

    expect(cubit.state.status, AddressesStatus.ready);
    expect(cubit.state.addresses.map((a) => a.id), ['addr-home', 'addr-work']);
    expect(cubit.state.rates, isNotEmpty);
  });

  test('load failure is the error state', () async {
    repository.failure = const NetworkFailure();

    await cubit.load();

    expect(cubit.state.status, AddressesStatus.error);
    expect(cubit.state.failure, const NetworkFailure());
  });

  test('adding a new address keeps the existing default', () async {
    await cubit.load();

    final saved = await cubit.saveAddress(
      const DeliveryAddress(
        label: 'Parents',
        recipientName: 'Demo Customer',
        phone: '01012345678',
        governorateCode: 'alexandria',
        city: 'Smouha',
        street: 'Victor Emmanuel',
        latitude: 31.2156,
        longitude: 29.9553,
      ),
    );

    expect(saved, isTrue);
    expect(cubit.state.notice, AddressesNotice.saved);
    expect(cubit.state.addresses, hasLength(3));
    expect(
      cubit.state.addresses.where((a) => a.isDefault).single.id,
      'addr-home',
    );
  });

  test('saving with make-default moves the default', () async {
    await cubit.load();

    await cubit.saveAddress(work.copyWith(isDefault: true));

    expect(
      cubit.state.addresses.where((a) => a.isDefault).single.id,
      'addr-work',
    );
    expect(cubit.state.addresses.first.id, 'addr-work');
  });

  test('set default promotes exactly one address', () async {
    await cubit.load();

    await cubit.setDefaultAddress('addr-work');

    expect(cubit.state.notice, AddressesNotice.defaultUpdated);
    expect(
      cubit.state.addresses.where((a) => a.isDefault).single.id,
      'addr-work',
    );
  });

  test('deleting the default promotes another address', () async {
    await cubit.load();

    await cubit.deleteAddress('addr-home');

    expect(cubit.state.notice, AddressesNotice.deleted);
    expect(cubit.state.addresses, hasLength(1));
    expect(cubit.state.addresses.single.isDefault, isTrue);
  });

  test('a save failure stays with the failure kept', () async {
    await cubit.load();
    repository.failure = const ServerFailure();

    final saved = await cubit.saveAddress(work);

    expect(saved, isFalse);
    expect(cubit.state.saving, isFalse);
    expect(cubit.state.failure, const ServerFailure());
  });
}
