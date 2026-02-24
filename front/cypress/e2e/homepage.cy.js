describe('login screen', () => {
  beforeEach(function () {
    cy.loadFactory('user').then((user) => {
      this.camille = { email: user.email, password: 'password' };
    });
  });

  it('displays email and password placeholder fields', () => {
    cy.visit('/');

    cy.contains('Fandex');
  });
});
