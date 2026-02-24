Cypress.Commands.add('loadFactory', (name, traits = [], attributes = {}) => {
  return cy
    .request({
      method: 'POST',
      url: '/api/v1/test/factories',
      headers: { 'x-browser': 'cypress-driven' },
      body: {
        factory: { name, traits, attributes }
      },
      failOnStatusCode: false
    })
    .then((resp) => {
      if (resp.status !== 201) {
        throw new Error(`Factory ${name} failed: ${JSON.stringify(resp.body)}`);
      }
      return resp.body;
    });
});
